export async function launchInSimulator(seconds, endsAt) {
  const params = new URLSearchParams({ seconds, endsAt });
  const response = await fetch('/simulator/start?' + params, {
    method: 'POST',
    headers: { 'X-Timer-Demo': '1' },
    keepalive: true,
  });
  if (!response.ok) throw new Error('TimerClip launch failed: ' + response.status);
}
