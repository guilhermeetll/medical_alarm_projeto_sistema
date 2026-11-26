import net from "net";
import fs from "fs";
import path from "path";

function startVentilator() {
  let intervalId: NodeJS.Timeout | null = null;
  let reconnecting = false;

  const connect = () => {
    reconnecting = false;
    const ventilatorClient = net.createConnection(
      { port: Number(process.env.BACKEND_PORT) || 23000, host: process.env.BACKEND_HOST || "backend" },
      () => {
        console.log("Ventilador conectado ao servidor");
        let fileNum = 1;

        if (intervalId) clearInterval(intervalId);
        intervalId = setInterval(() => {
          if (ventilatorClient.destroyed || !ventilatorClient.writable) return;
          fs.readFile(
            path.resolve(__dirname, "..", "tecme-files", `file${(fileNum % 1000) + 1}.bin`),
            "ascii",
            (err, data) => {
              if (err || ventilatorClient.destroyed || !ventilatorClient.writable) return;
              ventilatorClient.write(data);
            }
          );
          fileNum++;
        }, 700);
      }
    );

    const scheduleReconnect = (reason: string) => {
      if (reconnecting) return;
      reconnecting = true;
      if (intervalId) {
        clearInterval(intervalId);
        intervalId = null;
      }
      console.log(`Ventilador desconectado (${reason}). Reconectando em 3s...`);
      setTimeout(connect, 3000);
    };

    ventilatorClient.on("data", (data: string) => console.log(`Servidor diz: ${data}`));
    ventilatorClient.on("end", () => scheduleReconnect("end"));
    ventilatorClient.on("close", () => scheduleReconnect("close"));
    ventilatorClient.on("error", (err) => scheduleReconnect(err.message));
  };

  connect();
}

startVentilator();
