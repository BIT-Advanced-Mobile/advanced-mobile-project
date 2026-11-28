import { createApp } from "./app";
import { env } from "./config/env";
import { connectDatabase } from "./config/database";

async function main() {
  await connectDatabase();
  const app = createApp();
  app.listen(env.PORT, () => console.log(`CampusEats API sur http://localhost:${env.PORT}/api`));
}

main().catch((err) => {
  console.error("Echec du demarrage :", err);
  process.exit(1);
});
