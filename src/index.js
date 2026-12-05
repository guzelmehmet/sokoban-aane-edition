import "./main.css";
import { Elm } from "./Main.elm";
import * as Progress from "./services/Progress";
import { Capacitor } from "@capacitor/core";
import { Filesystem, Directory } from "@capacitor/filesystem";
import { Share } from "@capacitor/share";

Progress.get().then(progress => {
  const swipeEnabled = localStorage.getItem("sokobanSwipeEnabled") === "true";

  const app = Elm.Main.init({
    node: document.getElementById("root"),
    flags: { progress, swipeEnabled }
  });

  // Mommy Wins sesini Android WebView'de kullanıcı etkileşimiyle hazırla.
  const mommyAudio = new Audio("/sounds/mommy.mp3");
  mommyAudio.preload = "auto";

  const unlockMommyAudio = () => {
    mommyAudio.load();
    document.removeEventListener("pointerdown", unlockMommyAudio);
    document.removeEventListener("keydown", unlockMommyAudio);
  };

  document.addEventListener("pointerdown", unlockMommyAudio);
  document.addEventListener("keydown", unlockMommyAudio);

  app.ports.celebrate.subscribe(() => {
    mommyAudio.pause();
    mommyAudio.currentTime = 0;
    mommyAudio.play().catch(error => {
      console.warn("Mommy Wins sesi oynatılamadı:", error);
    });
  });

  let holdDelay = null;
  let repeatTimer = null;
  let activePointerId = null;

  const stopArrowRepeat = () => {
    if (holdDelay !== null) {
      clearTimeout(holdDelay);
      holdDelay = null;
    }

    if (repeatTimer !== null) {
      clearInterval(repeatTimer);
      repeatTimer = null;
    }

    activePointerId = null;
  };

  document.addEventListener("pointerdown", event => {
    const target = event.target;
    const button = target instanceof Element
      ? target.closest(".arrow-button")
      : null;

    if (!button) return;

    const direction =
      button.classList.contains("arrow-up") ? "up" :
      button.classList.contains("arrow-right") ? "right" :
      button.classList.contains("arrow-down") ? "down" :
      button.classList.contains("arrow-left") ? "left" : null;

    if (!direction) return;

    event.preventDefault();
    stopArrowRepeat();
    activePointerId = event.pointerId;

    if (button.setPointerCapture) {
      try {
        button.setPointerCapture(event.pointerId);
      } catch (_) {}
    }

    app.ports.arrowMove.send(direction);

    holdDelay = setTimeout(() => {
      if (activePointerId === event.pointerId) {
        repeatTimer = setInterval(() => {
          if (activePointerId === event.pointerId) {
            app.ports.arrowMove.send(direction);
          }
        }, 120);
      }
    }, 400);
  }, true);

  const releaseArrow = event => {
    if (activePointerId === event.pointerId) {
      stopArrowRepeat();
    }
  };

  document.addEventListener("pointerup", releaseArrow, true);
  document.addEventListener("pointercancel", releaseArrow, true);
  document.addEventListener("lostpointercapture", releaseArrow, true);
  window.addEventListener("blur", stopArrowRepeat);

  document.addEventListener("visibilitychange", () => {
    if (document.hidden) stopArrowRepeat();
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
  app.ports.exportProgress.subscribe(async progress => {
    const backup = JSON.stringify({
      app: "Sokoban",
      backupVersion: 1,
      progress
    }, null, 2);

    const fileName = "sokoban-yedek.json";

    try {
      if (Capacitor.isNativePlatform()) {
        const file = await Filesystem.writeFile({
          path: fileName,
          data: backup,
          directory: Directory.Cache
        });

        await Share.share({
          title: "Sokoban yedeği",
          text: "Oyun ilerleme yedeği",
          files: [file.uri],
          dialogTitle: "Yedeği kaydet veya paylaş"
        });
        return;
      }

      const blob = new Blob([backup], { type: "application/json" });
      const url = URL.createObjectURL(blob);
      const link = document.createElement("a");

      link.href = url;
      link.download = fileName;
      document.body.appendChild(link);
      link.click();
      link.remove();

      setTimeout(() => URL.revokeObjectURL(url), 1000);
    } catch (error) {
      console.error("Yedek dışa aktarılamadı:", error);
      alert("Yedek oluşturulamadı. Tekrar deneyin.");
    }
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

