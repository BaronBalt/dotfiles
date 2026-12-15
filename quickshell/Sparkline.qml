import QtQuick

// Filled line graph of values in 0..1, newest on the right.
Canvas {
    id: root
    property var values: []
    property int capacity: 60
    property color lineColor: Theme.mauve

    onValuesChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        // faint gridlines at 25/50/75%
        ctx.strokeStyle = Qt.rgba(Theme.surface0.r, Theme.surface0.g, Theme.surface0.b, 1);
        ctx.lineWidth = 1;
        for (const g of [0.25, 0.5, 0.75]) {
            const y = Math.round(height * g) + 0.5;
            ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(width, y); ctx.stroke();
        }
        if (values.length < 2) return;

        const step = width / (capacity - 1);
        const x0 = width - (values.length - 1) * step;
        const y = v => height - 1 - v * (height - 2);

        ctx.beginPath();
        ctx.moveTo(x0, height);
        values.forEach((v, i) => ctx.lineTo(x0 + i * step, y(v)));
        ctx.lineTo(width, height);
        ctx.closePath();
        const grad = ctx.createLinearGradient(0, 0, 0, height);
        grad.addColorStop(0, Qt.rgba(lineColor.r, lineColor.g, lineColor.b, 0.45));
        grad.addColorStop(1, Qt.rgba(lineColor.r, lineColor.g, lineColor.b, 0.02));
        ctx.fillStyle = grad;
        ctx.fill();

        ctx.beginPath();
        values.forEach((v, i) => i ? ctx.lineTo(x0 + i * step, y(v)) : ctx.moveTo(x0, y(v)));
        ctx.strokeStyle = lineColor;
        ctx.lineWidth = 1.5;
        ctx.stroke();
    }
}
