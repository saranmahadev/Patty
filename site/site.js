// The glass on the front page. It forgets everything when you leave.
{
  const $ = (id) => document.getElementById(id);
  const target = 2000;
  const taken = [];
  const draw = () => {
    const ml = taken.reduce((a, b) => a + b, 1200);
    const part = Math.min(ml / target, 1);
    $('ml').textContent = String(ml / 1000);
    $('left').textContent =
      ml < target
        ? `${Math.round(part * 100)}% of 2 L, ${target - ml} ml to go`
        : 'That is your 2 L for today';
    $('fill').style.transform = `translateY(${(1 - part) * 336}px)`;
    $('undo').disabled = taken.length === 0;
    for (const b of document.querySelectorAll('[data-ml]')) b.disabled = ml >= 4000;
  };
  for (const b of document.querySelectorAll('[data-ml]')) {
    b.addEventListener('click', () => {
      taken.push(+b.dataset.ml);
      draw();
    });
  }
  $('undo').addEventListener('click', () => {
    taken.pop();
    draw();
  });
  draw();
}
