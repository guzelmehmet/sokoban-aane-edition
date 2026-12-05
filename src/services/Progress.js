const PROGRESS_KEY = 'p';

const isNumeric = val =>
        typeof val === 'number' && Number.isFinite(val);

const isProgressValid = progress =>
        progress &&
        isNumeric(progress.levelNumber) &&
        isNumeric(progress.totalMoves) &&
        isNumeric(progress.totalPushes);

export const get = () => {
        const progressHash = localStorage.getItem(PROGRESS_KEY);

        return new Promise(resolve => {
                if (!progressHash) {
                        resolve(null);
                        return;
                }

                try {
                        const progressObject = JSON.parse(atob(progressHash));

                        if (!isProgressValid(progressObject)) {
                                resolve(null);
                                return;
                        }

                        // Eski kayıtları yeni formata dönüştür.
                        if (!Array.isArray(progressObject.completedLevels)) {
                                progressObject.completedLevels =
                                        Array.from(
                                                { length: progressObject.levelNumber },
                                                (_, index) => index
                                        );
                        }

                        if (!isNumeric(progressObject.unlockedLevel)) {
                                progressObject.unlockedLevel =
                                        Math.max(0, progressObject.levelNumber);
                        }

                        resolve(progressObject);
                } catch (e) {
                        console.error(e);
                        resolve(null);
                }
        });
};

export const save = ({
        levelNumber = 0,
        totalMoves = 0,
        totalPushes = 0,
        completedLevels = [],
        unlockedLevel = 0
}) => {
        const progress = {
                levelNumber,
                totalMoves,
                totalPushes,
                completedLevels,
                unlockedLevel
        };

        localStorage.setItem(PROGRESS_KEY, btoa(JSON.stringify(progress)));
};

export const clear = () => {
        localStorage.removeItem(PROGRESS_KEY);
};
