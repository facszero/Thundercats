(() => {
	const pad = document.getElementById('pad');
	const full = document.getElementById('fullscreen');
	const notice = document.getElementById('screen-notice');
	const buttons = [...pad.querySelectorAll('button')];
	const held = new Map();
	const touch = navigator.maxTouchPoints > 0 || matchMedia('(any-pointer: coarse)').matches;
	let game, noticeTimer;
	const enableMusic = document.getElementById('enable-music');
	const epilogue = document.getElementById('epilogue');
	const back = document.getElementById('ending-return');
	if (touch) back.textContent = 'Tocá la pantalla para volver al menú';
	function leaveEnding(event) {
		if (epilogue.hidden || event.target === enableMusic) return;
		event.preventDefault();
		event.stopImmediatePropagation();
		if (event.repeat || event.isComposing) return;
		game?.('return', 1);
		document.getElementById('canvas').focus({preventScroll:true});
	}
	window.addEventListener('keydown', leaveEnding, true);
	epilogue.addEventListener('click', leaveEnding);
	const theme = new Audio('menu.mp3');
	theme.loop = true;
	let inMenu = false;

	async function playTheme() {
		if (!inMenu || !theme.paused) return;
		try {
			await theme.play();
			enableMusic.hidden = true;
		} catch (error) {
			if (inMenu && error.name === 'NotAllowedError') enableMusic.hidden = false;
		}
	}

	function syncTheme(mode) {
		const active = ['intro', 'select', 'levels', 'epilogue'].includes(mode);
		if (inMenu === active) return;
		inMenu = active;
		if (active) {
			playTheme();
		} else {
			enableMusic.hidden = true;
			theme.pause();
			theme.currentTime = 0;
		}
	}

	enableMusic.addEventListener('click', playTheme);
	window.addEventListener('keydown', playTheme, true);
	window.addEventListener('pointerup', playTheme, true);

	function updateMovement() {
		const actions = new Set(held.values());
		for (const button of buttons) button.classList.toggle('held', actions.has(button.dataset.key));
		game?.('axis', Number(actions.has('right')) - Number(actions.has('left')));
	}
	function clear() {
		held.clear();
		updateMovement();
	}
	window.thunderPad = {
		testMode: new URLSearchParams(window.location.search).get('modo') === 'pruebas',
		connectGame(callback) { game = callback; return touch; },
		setLanes(active) { pad.querySelector('.lane-keys').hidden = !active; },
		setSpecial(active) { pad.querySelector('[data-key="special"]').disabled = !active; },
		setMode(mode) {
			epilogue.hidden = mode !== 'epilogue';
			full.hidden = !epilogue.hidden;
			if (!epilogue.hidden) {
				epilogue.scrollTop = 0;
				back.focus({preventScroll:true});
			}
			syncTheme(mode);
			pad.querySelector('.lane-keys').hidden = true;
			clear();
			const playing = ['walk','ride','canopy','fortress','mists','chapter'].includes(mode);
			document.body.classList.toggle('playing', playing);
			if (playing) positionFull();
			pad.hidden = !touch || !playing;
			pad.querySelector('[data-key="attack"]').hidden = !['ride','canopy','fortress','mists','chapter'].includes(mode);
		}
	};
	for (const button of buttons) {
		button.addEventListener('pointerdown', event => {
			event.preventDefault();
			button.setPointerCapture(event.pointerId);
			const key = button.dataset.key;
			const wasHeld = [...held.values()].includes(key);
			held.set(event.pointerId, key);
			updateMovement();
			if (!wasHeld && ['up','down','jump','attack','special'].includes(key)) game?.(key, 1);
		});
		const release = event => { if (held.delete(event.pointerId)) updateMovement(); };
		for (const type of ['pointerup','pointercancel','lostpointercapture']) button.addEventListener(type, release);
		button.addEventListener('contextmenu', event => event.preventDefault());
	}
	window.addEventListener('blur', clear);
	document.addEventListener('visibilitychange', () => { if (document.hidden) clear(); });

	const isFull = () => Boolean(document.fullscreenElement || document.webkitFullscreenElement);
	function positionFull() {
		full.classList.remove('hud-gap');
		const gutter = (innerWidth - innerHeight * 16 / 9) / 2;
		full.classList.toggle('hud-gap', gutter < innerWidth - full.getBoundingClientRect().left + 4);
	}
	window.addEventListener('resize', positionFull);
	function syncFull() {
		positionFull();
		full.title = isFull() ? 'Salir de pantalla completa' : 'Pantalla completa';
		full.setAttribute('aria-label', full.title);
		full.setAttribute('aria-pressed', String(isFull()));
	}
	full.addEventListener('click', async () => {
		try {
			const root = document.documentElement;
			if (isFull()) await (document.exitFullscreen || document.webkitExitFullscreen).call(document);
			else await (root.requestFullscreen || root.webkitRequestFullscreen).call(root);
			document.getElementById('canvas').focus({preventScroll:true});
		} catch {
			notice.textContent = 'Este navegador no permite activar la pantalla completa aquí.';
			notice.hidden = false;
			clearTimeout(noticeTimer);
			noticeTimer = setTimeout(() => { notice.hidden = true; }, 3500);
		}
	});
	document.addEventListener('fullscreenchange', syncFull);
	document.addEventListener('webkitfullscreenchange', syncFull);
	syncFull();
})();
