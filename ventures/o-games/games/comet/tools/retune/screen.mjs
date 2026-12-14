// Fast bot screen (memo mode, same rule as bot-time.mjs). Usage: node screen.mjs <gameDir> <sigma> <seed> <levels csv> [n=30]
const [G, sig, seed, list, n = 30] = process.argv.slice(2);
const { LEVELS } = await import(G + '/src/levels.js');
const { botStats } = await import('../lib/eval.mjs');
for (const l of list.split(',').map(Number)) {
  const b = botStats(LEVELS[l - 1], +sig, +n, +seed, 40, 'memo');
  console.log(JSON.stringify({ level: l, name: LEVELS[l - 1].name, medianAttempts: b.median, meanAttempts: +b.mean.toFixed(2), firstTry: +b.first.toFixed(2), capped: b.capped, simSecPerClear: +b.simSec.toFixed(1) }));
}
