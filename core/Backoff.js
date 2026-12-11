.pragma library

// Waiting before starting a long-running helper again after it stopped:
// 1 s, 2 s, 4 s ... up to `max` ms. A helper that ran long enough counts
// as healthy, so its next stop starts the count again.

function delay(attempt, max) {
    const cap = max > 0 ? max : 60000;
    const n = Math.max(0, Math.floor(Number(attempt) || 0));
    return Math.min(cap, 1000 * Math.pow(2, Math.min(n, 16)));
}

function healthy(startedAt, stoppedAt, minRun) {
    return stoppedAt - startedAt >= (minRun > 0 ? minRun : 30000);
}
