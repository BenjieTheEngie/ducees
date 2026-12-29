'use strict';
const canvas = document.getElementById('game');
const loading = document.getElementById('loading');
const progress = document.getElementById('progress');
const info = document.getElementById('info');
const portrait = window.matchMedia('(orientation:portrait)');
let started = false;
function fail(err) {
    console.error(err);
    loading.hidden = false;
    progress.hidden = true;
    info.textContent = 'Launch failed. ' + (err.message || err);
    document.getElementById('retry').hidden = false;
}
// Use the landscape device aspect ratio without allocating a full Retina
// framebuffer. All touch positions are mapped by Godot from the canvas.
function resize() {
    if (portrait.matches) {
        if (started) window.dispatchEvent(new Event('blur'));
        return;
    }
    const ratio = innerWidth / innerHeight;
    const width = Math.round(648 * Math.max(16/9, ratio));
    const height = Math.round(width/ratio);
    if (canvas.width !== width) canvas.width = width;
    if (canvas.height !== height) canvas.height = height;
    if (!started) launch().catch(fail);
}
async function launch() {
    started = true;
    const missing = Engine.getMissingFeatures({threads:false});
    if (missing.length) throw new Error(missing.join(' / '));
    if (!window.DecompressionStream) throw new Error('Please update Safari.');
    const engine = new Engine({
        canvas, executable:'index', canvasResizePolicy:0,
        fileSizes:{'index.wasm':WASM_BYTES,'index.pck':PACK_BYTES},
        onProgress(current,total) {
            if (total) progress.value = current/total;
            if (total && current >= total) info.textContent = 'Opening the store…';
        },
        onPrintError(message) {
            console.error(message);
            if (/SCRIPT ERROR|Failed loading resource|Parse Error/.test(message) && !loading.hidden) fail(message);
        }
    });
    await engine.startGame();
    canvas.focus();
    loading.hidden = true;
}
window.addEventListener('unhandledrejection', event => {
    if (!loading.hidden) fail(event.reason || 'Could not load Duckees.');
});
window.addEventListener('resize',resize);
canvas.addEventListener('contextmenu', e => e.preventDefault());
resize();
