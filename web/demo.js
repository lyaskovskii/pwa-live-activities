import { launchInSimulator } from './live-activity.js';

const mode = document.querySelector('#mode');
const status = document.querySelector('#status');
const start = document.querySelector('#start');
const options = document.querySelectorAll('[data-seconds]');
const time = document.querySelector('#time');
let seconds = Number(localStorage.getItem('seconds')) || 180;
let endsAt = Number(localStorage.getItem('endsAt'));
let launchStatus = 'Таймер идёт в PWA.';

mode.textContent = navigator.standalone || matchMedia('(display-mode: standalone)').matches
  ? 'PWA · с экрана «Домой»'
  : 'Браузер';

function render() {
  const remaining = Math.ceil((endsAt - Date.now()) / 1000);
  const running = remaining > 0;
  const value = running ? remaining : seconds;
  time.textContent = [Math.floor(value / 60), value % 60]
    .map(part => String(part).padStart(2, '0')).join(':');
  for (const button of options) {
    button.disabled = running;
    button.setAttribute('aria-pressed', Number(button.dataset.seconds) === seconds);
  }
  start.disabled = running;
  start.textContent = running ? 'Отдых идёт' : 'Начать отдых';
  if (running) status.textContent = launchStatus;
  else if (endsAt) status.textContent = 'Отдых завершён.';
}

for (const button of options) {
  button.onclick = () => {
    seconds = Number(button.dataset.seconds);
    render();
  };
}

start.onclick = async () => {
  endsAt = Date.now() + seconds * 1000;
  launchStatus = 'Запускаем TimerClip через Mac…';
  localStorage.setItem('endsAt', endsAt);
  localStorage.setItem('seconds', seconds);
  render();
  try {
    await launchInSimulator(seconds, endsAt);
    launchStatus = 'TimerClip открыт через Mac.';
  } catch {
    launchStatus = 'Не удалось открыть TimerClip. Таймер продолжается в PWA.';
  }
  render();
};

render();
setInterval(render, 1000);
document.addEventListener('visibilitychange', render);
