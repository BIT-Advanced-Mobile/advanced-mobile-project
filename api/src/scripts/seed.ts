import argon2 from "argon2";
import mongoose from "mongoose";
import { connectDatabase, disconnectDatabase } from "../config/database";
import { Dish, Menu, TimeSlot, User } from "../models";

function requiredEnv(name: string): string {
  const value = process.env[name];
  if (!value) throw new Error("Variable requise pour le seed : " + name);
  return value;
}

async function seed() {
  const adminEmail = requiredEnv("SEED_ADMIN_EMAIL").trim().toLowerCase();
  const adminPassword = requiredEnv("SEED_ADMIN_PASSWORD");
  if (adminPassword.length < 12) {
    throw new Error("SEED_ADMIN_PASSWORD doit contenir au moins 12 caracteres.");
  }
  await connectDatabase();

  try {
    const passwordHash = await argon2.hash(adminPassword, { type: argon2.argon2id });
    await User.updateOne(
      { email: adminEmail },
      {
        $setOnInsert: {
          name: process.env.SEED_ADMIN_NAME?.trim() || "CampusEats Admin",
          email: adminEmail,
          passwordHash,
          role: "admin",
          isActive: true,
        },
      },
      { upsert: true }
    );

    const seedDishes = [
      { name: "Riz sauce", description: "Plat de demonstration", price: 1200, category: "Repas" },
      { name: "Jus local", description: "Boisson de demonstration", price: 300, category: "Boisson" },
    ];
    const dishes = [];
    for (const data of seedDishes) {
      const dish = await Dish.findOneAndUpdate(
        { name: data.name, isDeleted: false },
        { $setOnInsert: data },
        { new: true, upsert: true }
      );
      dishes.push(dish);
    }

    const date = new Date().toISOString().slice(0, 10);
    await Menu.updateOne(
      { date },
      { $setOnInsert: { date, title: "Menu du jour", dishes: dishes.map((dish) => dish._id), isActive: true, isPublished: true, isDeleted: false } },
      { upsert: true }
    );

    const slotTimes = [
      { startTime: "11:00", endTime: "12:00" },
      { startTime: "12:00", endTime: "13:00" },
    ];
    for (const times of slotTimes) {
      await TimeSlot.updateOne(
        { date, ...times },
        { $setOnInsert: { date, ...times, capacity: 40, bookedCount: 0, isActive: true, isDeleted: false } },
        { upsert: true }
      );
    }

    console.log("Seed CampusEats termine. Compte admin :", adminEmail);
  } finally {
    await disconnectDatabase();
  }
}

seed().catch(async (error) => {
  console.error("Echec du seed :", error);
  if (mongoose.connection.readyState !== 0) await disconnectDatabase();
  process.exitCode = 1;
});
