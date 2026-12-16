// The game opens in a full tab.
//
// A browser action defaults to a popup a few hundred pixels wide, which is the
// wrong shape for a board and a command console. There is no popup here at
// all: clicking the toolbar icon opens the game as a page.
//
// chrome.tabs.create needs no permission, which is the point. The extension
// declares none at all, and it must stay that way: an update that adds a
// permission is disabled until every user approves it, and some never will.
chrome.action.onClicked.addListener(() => {
  chrome.tabs.create({ url: chrome.runtime.getURL('index.html') });
});
