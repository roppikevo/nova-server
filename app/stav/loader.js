// Ukazovatel modelu a API udaje: nacita widget zo sluzby stavu na tom istom serveri (port 18093)
(() => { const s = document.createElement("script"); s.src = location.protocol + "//" + location.hostname + ":18093/widget.js"; document.head.append(s); })();
