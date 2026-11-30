import { createApp } from "./app";
import { env } from "./config/env";
import { connectDatabase } from "./config/database";

async function main() {
  await connectDatabase();
  const app = createApp();
  app.listen(env.PORT, "0.0.0.0", () =>
    console.log(
      `CampusEats API: http://192.168.100.51:${env.PORT}/api (listening on 0.0.0.0)`,
    ),
  );
}

main().catch((err) => {
  console.error("Echec du demarrage :", err);
  process.exit(1);
});
