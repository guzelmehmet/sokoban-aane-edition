import "./main.css";
import { Elm } from "./Main.elm";
import * as Progress from "./services/Progress";

Progress.get().then(progress => {
  const swipeEnabled = localStorage.getItem("sokobanSwipeEnabled") === "true";

  const app = Elm.Main.init({
    node: document.getElementById("root"),
    flags: { progress, swipeEnabled }
  });

  app.ports.setSwipeEnabled.subscribe(enabled => {
    localStorage.setItem("sokobanSwipeEnabled", String(enabled));
  });

  app.ports.saveProgress.subscribe(levelNumber => {
    Progress.save(levelNumber);
  });

  app.ports.clearProgress.subscribe(levelNumber => {
    Progress.clear();
  });

  // İlerlemeyi JSON dosyası olarak dışa aktar.
  app.ports.exportProgress.subscribe(progress => {
    const blob = new Blob(
      [JSON.stringify({
        app: "Sokoban",
        backupVersion: 1,
        progress
      }, null, 2)],
      { type: "application/json" }
    );

    const url = URL.createObjectURL(blob);
    const link = document.createElement("a");

    link.href = url;
    link.download = "sokoban-yedek.json";
    link.click();

    URL.revokeObjectURL(url);
  });

  // JSON yedek dosyasını seç ve Elm'e gönder.
  app.ports.requestImportProgress.subscribe(() => {
    const input = document.createElement("input");
    input.type = "file";
    input.accept = ".json,application/json";

    input.onchange = () => {
      const file = input.files && input.files[0];

      if (!file) return;

      const reader = new FileReader();

      reader.onload = () => {
        try {
          const data = JSON.parse(reader.result);

          let progress;

          if (data.app === "Sokoban") {
            if (data.backupVersion !== 1 || !data.progress) {
              throw new Error("Unsupported backup version");
            }
            progress = data.progress;
          } else if (data.levelNumber !== undefined) {
            // Eski biçimdeki yedekleri de destekle.
            progress = data;
          } else {
            throw new Error("Invalid backup");
          }

          app.ports.importProgress.send(progress);
        } catch (error) {
          alert("Yedek dosyası okunamadı veya JSON biçimi geçersiz.");
        }
      };

      reader.readAsText(file);
    };

    input.click();
  });

  // Animate soko. This is not nice. Should ideally be handled by Elm.
  const sokoSprites = [
    "soko-0",
    "soko-1",
    "soko-2",
    "soko-3",
    "soko-2",
    "soko-1"
  ];
  let sokoSpriteIndex = 0;

  setInterval(function() {
    const soko = document.getElementById("soko");

    if (soko) {
      soko.classList.remove(sokoSprites[sokoSpriteIndex]);

      sokoSpriteIndex = (sokoSpriteIndex + 1) % 5;
    }
  }, 300);

  const paintNextSoko = () => {
    const soko = document.getElementById("soko");
    if (soko) {
      soko.classList.add(sokoSprites[sokoSpriteIndex]);
    }
    requestAnimationFrame(paintNextSoko);
  };

  requestAnimationFrame(paintNextSoko);
});

