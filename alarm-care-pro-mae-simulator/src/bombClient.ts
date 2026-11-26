import net from "net";
import fs from "fs";
import path from "path";

function startBomb() {
  let intervalId: NodeJS.Timeout | null = null;
  let reconnecting = false;

  const connect = () => {
    reconnecting = false;
    const bombClient = net.createConnection(
      { port: Number(process.env.BACKEND_PORT) || 22001, host: process.env.BACKEND_HOST || "backend" },
      () => {
        console.log("Bomba conectada ao servidor");
        let fileNum = 1;

        if (intervalId) clearInterval(intervalId);
        intervalId = setInterval(() => {
          if (bombClient.destroyed || !bombClient.writable) return;
          fs.readFile(
            path.resolve(__dirname, "..", "samtronic-files", `file${(fileNum % 7) + 1}.txt`),
            "ascii",
            (err, data) => {
              if (err || bombClient.destroyed || !bombClient.writable) return;
              bombClient.write(Buffer.from(data));
            }
          );
          fileNum++;
        }, 1000);
      }
    );

    const scheduleReconnect = (reason: string) => {
      if (reconnecting) return;
      reconnecting = true;
      if (intervalId) {
        clearInterval(intervalId);
        intervalId = null;
      }
      console.log(`Bomba desconectada (${reason}). Reconectando em 3s...`);
      setTimeout(connect, 3000);
    };

    bombClient.on("data", (data) => console.log(data));
    bombClient.on("end", () => scheduleReconnect("end"));
    bombClient.on("close", () => scheduleReconnect("close"));
    bombClient.on("error", (err) => scheduleReconnect(err.message));
  };

  connect();
}

startBomb();
