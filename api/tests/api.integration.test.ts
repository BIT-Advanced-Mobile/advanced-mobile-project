import mongoose from "mongoose";
import { MongoMemoryServer } from "mongodb-memory-server";
import request from "supertest";
import argon2 from "argon2";
import jwt from "jsonwebtoken";
import { createApp } from "../src/app";
import { env } from "../src/config/env";
import { User, Dish, Menu, TimeSlot, Order, UserRole } from "../src/models";

jest.setTimeout(120000);

const app = createApp();
let mongoServer: MongoMemoryServer;

async function createUser(role: UserRole, email = role + "@campuseats.test") {
  return User.create({
    name: role + " User",
    email,
    passwordHash: await argon2.hash("CampusEats-test-password", { type: argon2.argon2id }),
    role,
  });
}

function accessToken(user: { id: string; role: UserRole }) {
  return jwt.sign(
    { sub: user.id, role: user.role, type: "access" },
    env.JWT_ACCESS_SECRET,
    { expiresIn: "15m" }
  );
}

function futureSlotDate(days = 2) {
  const date = new Date(Date.now() + days * 24 * 60 * 60 * 1000);
  return date.toISOString().slice(0, 10);
}

function makeOrder(token: string, timeSlotId: string, dishId: string) {
  return request(app).post("/api/orders").set("Authorization", "Bearer " + token).send({
    timeSlotId,
    items: [{ dishId, quantity: 2, unitPrice: 1 }],
  });
}

beforeAll(async () => {
  mongoServer = await MongoMemoryServer.create();
  await mongoose.connect(mongoServer.getUri(), { dbName: "campuseats_test" });
  await Promise.all([User, Dish, Menu, TimeSlot, Order].map((model) => model.syncIndexes()));
});

afterAll(async () => {
  await mongoose.disconnect();
  await mongoServer.stop();
});

beforeEach(async () => {
  await Promise.all(Object.values(mongoose.connection.collections).map((collection) => collection.deleteMany({})));
});

describe("CampusEats API integration", () => {
  it("serves health, OpenAPI JSON, and Swagger UI", async () => {
    const health = await request(app).get("/api/health").expect(200);
    expect(health.body.data.status).toBe("up");

    const contract = await request(app).get("/api/docs.json").expect(200);
    expect(contract.body.openapi).toBe("3.0.3");
    expect(contract.body.paths["/orders/{id}/cancel"]).toBeDefined();
    expect(contract.body.paths["/orders/me"]).toBeDefined();

    const docs = await request(app).get("/api/docs/").expect(200);
    expect(docs.text).toContain("swagger-ui");
  });

  it("registers students, ignores a submitted role, and rejects invalid login", async () => {
    const created = await request(app).post("/api/auth/register").send({
      name: "Awa Student",
      email: "awa@campuseats.test",
      password: "Strong-password-123",
      role: "admin",
    }).expect(201);

    expect(created.body.data.user.role).toBe("student");
    expect(created.body.data.user.passwordHash).toBeUndefined();

    const profile = await request(app).get("/api/auth/me")
      .set("Authorization", "Bearer " + created.body.data.accessToken)
      .expect(200);
    expect(profile.body.data.email).toBe("awa@campuseats.test");

    await request(app).post("/api/auth/login").send({
      email: "awa@campuseats.test",
      password: "incorrect-password",
    }).expect(401);
  });

  it("allows staff to create dishes and menus, and exposes them through public catalog routes", async () => {
    const staff = await createUser("staff");
    const token = accessToken(staff);
    const dishResponse = await request(app).post("/api/dishes")
      .set("Authorization", "Bearer " + token)
      .send({ name: "Riz sauce", description: "Plat du jour", price: 1250, category: "Repas" })
      .expect(201);
    const dishId = dishResponse.body.data.id;

    const menu = await request(app).post("/api/menus")
      .set("Authorization", "Bearer " + token)
      .send({ date: futureSlotDate(), dishIds: [dishId] })
      .expect(201);
    expect(menu.body.data.dishes[0].id).toBe(dishId);

    const unpublishedMenus = await request(app).get("/api/menus?date=" + futureSlotDate()).expect(200);
    expect(unpublishedMenus.body.data.total).toBe(0);
    await request(app).put("/api/menus/" + menu.body.data.id)
      .set("Authorization", "Bearer " + token)
      .send({ isPublished: true })
      .expect(200);

    const dishes = await request(app).get("/api/dishes?category=Repas").expect(200);
    expect(dishes.body.data.total).toBe(1);
    const menus = await request(app).get("/api/menus?date=" + futureSlotDate()).expect(200);
    expect(menus.body.data.total).toBe(1);

    await request(app).delete("/api/dishes/" + dishId)
      .set("Authorization", "Bearer " + token)
      .expect(200);
    const afterDisable = await request(app).get("/api/dishes").expect(200);
    expect(afterDisable.body.data.total).toBe(0);
  });

  it("reserves capacity atomically, calculates totals on the server, and releases capacity on cancellation", async () => {
    const student = await createUser("student");
    const token = accessToken(student);
    const dish = await Dish.create({ name: "Tô", price: 300, category: "Repas" });
    const slot = await TimeSlot.create({
      date: futureSlotDate(),
      startTime: "12:00",
      endTime: "13:00",
      capacity: 1,
    });

    const first = await makeOrder(token, slot.id, dish.id).expect(201);
    expect(first.body.data.totalAmount).toBe(600);
    expect(first.body.data.items[0].unitPrice).toBe(300);

    const full = await makeOrder(token, slot.id, dish.id).expect(409);
    expect(full.body.code).toBe("TIME_SLOT_FULL");

    await request(app).patch("/api/orders/" + first.body.data.id + "/cancel")
      .set("Authorization", "Bearer " + token)
      .expect(200);

    const refreshedSlot = await TimeSlot.findById(slot.id);
    expect(refreshedSlot?.bookedCount).toBe(0);

    await makeOrder(token, slot.id, dish.id).expect(201);
  });

  it("rejects student cancellation after the configured deadline", async () => {
    const student = await createUser("student");
    const token = accessToken(student);
    const dish = await Dish.create({ name: "Pâte", price: 200, category: "Repas" });
    const startsAt = new Date(Date.now() + 15 * 60 * 1000);
    const slot = await TimeSlot.create({
      date: startsAt.toISOString().slice(0, 10),
      startTime: startsAt.toISOString().slice(11, 16),
      endTime: new Date(startsAt.getTime() + 60 * 60 * 1000).toISOString().slice(11, 16),
      capacity: 1,
    });
    const order = await makeOrder(token, slot.id, dish.id).expect(201);

    const cancelled = await request(app).patch("/api/orders/" + order.body.data.id + "/cancel")
      .set("Authorization", "Bearer " + token)
      .expect(409);
    expect(cancelled.body.code).toBe("CANCELLATION_DEADLINE_PASSED");
  });

  it("enforces staff status transitions and records each change", async () => {
    const student = await createUser("student");
    const staff = await createUser("staff", "staff2@campuseats.test");
    const dish = await Dish.create({ name: "Riz", price: 100, category: "Repas" });
    const slot = await TimeSlot.create({
      date: futureSlotDate(),
      startTime: "12:00",
      endTime: "13:00",
      capacity: 2,
    });
    const order = await makeOrder(accessToken(student), slot.id, dish.id).expect(201);
    const staffToken = accessToken(staff);

    await request(app).patch("/api/staff/orders/" + order.body.data.id + "/status")
      .set("Authorization", "Bearer " + staffToken)
      .send({ status: "ready" })
      .expect(409);

    for (const status of ["preparing", "ready", "collected"]) {
      await request(app).patch("/api/staff/orders/" + order.body.data.id + "/status")
        .set("Authorization", "Bearer " + staffToken)
        .send({ status })
        .expect(200);
    }

    const stored = await Order.findById(order.body.data.id);
    expect(stored?.status).toBe("collected");
    expect(stored?.statusHistory).toHaveLength(4);
  });

  it("lets an admin change roles and deactivate accounts immediately", async () => {
    const admin = await createUser("admin");
    const student = await createUser("student", "another@campuseats.test");
    const adminToken = accessToken(admin);
    const studentToken = accessToken(student);

    const list = await request(app).get("/api/admin/users?role=student&search=another")
      .set("Authorization", "Bearer " + adminToken)
      .expect(200);
    expect(list.body.data.total).toBe(1);

    await request(app).patch("/api/admin/users/" + student.id + "/role")
      .set("Authorization", "Bearer " + adminToken)
      .send({ role: "staff" })
      .expect(200);

    await request(app).patch("/api/admin/users/" + student.id + "/status")
      .set("Authorization", "Bearer " + adminToken)
      .send({ isActive: false })
      .expect(200);

    await request(app).get("/api/auth/me")
      .set("Authorization", "Bearer " + studentToken)
      .expect(401);
  });

  it("registers and removes an FCM device token", async () => {
    const student = await createUser("student");
    const token = accessToken(student);
    const fcmToken = "fcm-token-for-device-test-1234567890";

    await request(app).post("/api/users/me/fcm-token")
      .set("Authorization", "Bearer " + token)
      .send({ token: fcmToken })
      .expect(200);
    expect((await User.findById(student.id))?.fcmTokens).toContain(fcmToken);

    await request(app).delete("/api/users/me/fcm-token")
      .set("Authorization", "Bearer " + token)
      .send({ token: fcmToken })
      .expect(200);
    expect((await User.findById(student.id))?.fcmTokens).not.toContain(fcmToken);
  });

  it("returns string ids and populated time slots from /orders/me", async () => {
    const student = await createUser("student");
    const dish = await Dish.create({ name: "Riz", price: 250 });
    const slot = await TimeSlot.create({ date: futureSlotDate(), startTime: "12:00", endTime: "13:00", capacity: 3 });
    const token = accessToken(student);
    const created = await makeOrder(token, slot.id, dish.id).expect(201);
    expect(created.body.data.orderId).toBe(created.body.data.id);
    expect(created.body.data.status).toBe("received");
    expect(created.body.data.totalAmount).toBe(500);

    const listed = await request(app).get("/api/orders/me").set("Authorization", "Bearer " + token).expect(200);
    expect(typeof listed.body.data.items[0].timeSlotId).toBe("string");
    expect(listed.body.data.items[0].timeSlot).toEqual(expect.objectContaining({ remaining: 2 }));
  });

  it("allows only one of two parallel orders to take the last place", async () => {
    const studentA = await createUser("student", "parallel-a@campuseats.test");
    const studentB = await createUser("student", "parallel-b@campuseats.test");
    const dish = await Dish.create({ name: "Riz", price: 250 });
    const slot = await TimeSlot.create({ date: futureSlotDate(), startTime: "12:00", endTime: "13:00", capacity: 1 });

    const results = await Promise.all([
      makeOrder(accessToken(studentA), slot.id, dish.id),
      makeOrder(accessToken(studentB), slot.id, dish.id),
    ]);
    expect(results.map((result) => result.status).sort()).toEqual([201, 409]);
    expect((await TimeSlot.findById(slot.id))?.bookedCount).toBe(1);
    expect(await Order.countDocuments({ timeSlotId: slot.id })).toBe(1);
  });

  it("rotates refresh tokens independently across devices and logs out one device", async () => {
    const password = "CampusEats-test-password";
    const user = await User.create({
      name: "Multi Device",
      email: "multi-device@campuseats.test",
      passwordHash: await argon2.hash(password, { type: argon2.argon2id }),
      role: "student",
    });
    const login = () => request(app).post("/api/auth/login").send({ email: user.email, password }).expect(200);
    const deviceA = (await login()).body.data;
    const deviceB = (await login()).body.data;

    const rotatedA = (await request(app).post("/api/auth/refresh").send({ refreshToken: deviceA.refreshToken }).expect(200)).body.data;
    await request(app).post("/api/auth/refresh").send({ refreshToken: deviceA.refreshToken }).expect(401);
    const rotatedB = (await request(app).post("/api/auth/refresh").send({ refreshToken: deviceB.refreshToken }).expect(200)).body.data;

    await request(app).post("/api/auth/logout")
      .set("Authorization", "Bearer " + deviceA.accessToken)
      .send({ refreshToken: rotatedA.refreshToken })
      .expect(200);
    await request(app).post("/api/auth/refresh").send({ refreshToken: rotatedA.refreshToken }).expect(401);
    await request(app).post("/api/auth/refresh").send({ refreshToken: rotatedB.refreshToken }).expect(200);
  });

  it("does not rate-limit eight consecutive successful logins", async () => {
    const password = "CampusEats-test-password";
    const user = await User.create({
      name: "Rate Limit",
      email: "rate-limit@campuseats.test",
      passwordHash: await argon2.hash(password, { type: argon2.argon2id }),
      role: "student",
    });
    for (let attempt = 0; attempt < 8; attempt += 1) {
      await request(app).post("/api/auth/login").send({ email: user.email, password }).expect(200);
    }
  });
});
