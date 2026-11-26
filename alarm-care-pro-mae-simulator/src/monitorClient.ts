import net from "net";
import fs from "fs";
import path from "path";

function startMonitor(id: string) {
  let intervalId: NodeJS.Timeout | null = null;
  let reconnecting = false;

  const connect = () => {
    reconnecting = false;
    const client = net.createConnection(
      { port: Number(process.env.BACKEND_PORT) || 2222, host: process.env.BACKEND_HOST || "backend" },
      () => {
        console.log(`Monitor ${id} conectado ao servidor`);
        let fileNum = 1;

        if (intervalId) clearInterval(intervalId);
        intervalId = setInterval(() => {
          if (client.destroyed || !client.writable) return;
          fs.readFile(
            path.resolve(__dirname, "..", "prolife-files", `file(${(fileNum % 489) + 1}).hl7`),
            "ascii",
            (err, data) => {
              if (err || client.destroyed || !client.writable) return;
              const modifiedData = data.replace("northern", id);
              client.write(modifiedData);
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
      console.log(`Monitor ${id} desconectado (${reason}). Reconectando em 3s...`);
      setTimeout(connect, 3000);
    };

    client.on("data", (data) => console.log(`${id} recebeu: ${data}`));
    client.on("end", () => scheduleReconnect("end"));
    client.on("close", () => scheduleReconnect("close"));
    client.on("error", (err) => scheduleReconnect(err.message));
  };

  connect();
}

// Inicia dois monitores com reconexão automática
startMonitor("MONITOR001");
setTimeout(() => startMonitor("MONITOR002"), 1500);
