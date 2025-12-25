const script = document.createElement('script');
script.src = chrome.runtime.getURL('inject.js');
script.onload = function () {
    this.remove(); // Clean up the tag after loading
};
(document.head || document.documentElement).appendChild(script);