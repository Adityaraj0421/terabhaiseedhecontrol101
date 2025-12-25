(function () {
    console.log("🎮 Xbox Virtual Controller: Injection Started");

    let virtualGamepad = {
        id: "Xbox 360 Controller (Standard)",
        index: 0,
        connected: true,
        timestamp: 0,
        mapping: "standard",
        axes: [0, 0, 0, 0],
        buttons: Array(17).fill().map(() => ({ pressed: false, value: 0 }))
    };

    // 1. Override the Browser API
    navigator.getGamepads = function () {
        return [virtualGamepad, null, null, null];
    };

    // 2. Connect to the Bridge
    const ws = new WebSocket('ws://localhost:3000');

    ws.onopen = () => {
        console.log("✅ Extension connected to Mac Bridge");

        // --- THE FIX ---
        // We use a GENERIC event. This wakes up Xbox without crashing the browser.
        window.dispatchEvent(new Event('gamepadconnected'));
        window.dispatchEvent(new Event('gamepadbuttondown'));
    };

    ws.onmessage = (event) => {
        const data = JSON.parse(event.data);

        virtualGamepad.axes[0] = data.leftStickX;
        virtualGamepad.axes[1] = data.leftStickY;
        virtualGamepad.axes[2] = data.rightStickX;
        virtualGamepad.axes[3] = data.rightStickY;

        const setBtn = (i, p, v) => {
            virtualGamepad.buttons[i].pressed = p;
            virtualGamepad.buttons[i].value = v !== undefined ? v : (p ? 1 : 0);
        };

        setBtn(0, data.buttonA); setBtn(1, data.buttonB);
        setBtn(2, data.buttonX); setBtn(3, data.buttonY);
        setBtn(4, data.leftBumper); setBtn(5, data.rightBumper);
        setBtn(6, data.leftTrigger > 0.1, data.leftTrigger);
        setBtn(7, data.rightTrigger > 0.1, data.rightTrigger);
        setBtn(8, data.buttonBack); setBtn(9, data.buttonStart);
        setBtn(10, data.leftStickClick); setBtn(11, data.rightStickClick);
        setBtn(12, data.dpadUp); setBtn(13, data.dpadDown);
        setBtn(14, data.dpadLeft); setBtn(15, data.dpadRight);
        setBtn(16, data.buttonGuide);

        virtualGamepad.timestamp = performance.now();
    };
})();