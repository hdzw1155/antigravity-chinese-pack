"use strict";

const { dictionary, dictionaryLower, coreWords } = require("./zh-CN");

const TOP_MENU_LABELS = new Set(["File", "Edit", "View", "Window", "Help"]);

function translateMenuString(str) {
  if (!str || typeof str !== "string") return str;
  const trimmed = str.trim();
  if (!trimmed) return str;

  if (dictionary[trimmed]) return dictionary[trimmed];
  const lower = trimmed.toLowerCase();
  if (dictionaryLower[lower]) return dictionaryLower[lower];

  // 托盘动态智能体计数
  const agentMatch = trimmed.match(/^(\d+)\s+agents?\s+running$/i);
  if (agentMatch) {
    return `${agentMatch[1]} 个智能体运行中`;
  }
  if (/^no\s+agents?\s+running$/i.test(trimmed)) {
    return "暂无运行中的智能体";
  }

  if (coreWords[lower]) return coreWords[lower];

  return str;
}

function translateMenuItems(items, preserveTopLabels = false) {
  if (!items || !Array.isArray(items)) return items;
  for (let i = 0; i < items.length; i++) {
    const item = items[i];
    if (!item) continue;
    if (item.label && !(preserveTopLabels && TOP_MENU_LABELS.has(item.label))) {
      item.label = translateMenuString(item.label);
    }
    if (item.sublabel) {
      item.sublabel = translateMenuString(item.sublabel);
    }
    if (item.toolTip) {
      item.toolTip = translateMenuString(item.toolTip);
    }
    if (item.submenu) {
      if (Array.isArray(item.submenu)) {
        translateMenuItems(item.submenu, false);
      } else if (item.submenu.items && Array.isArray(item.submenu.items)) {
        translateMenuItems(item.submenu.items, false);
      }
    }
  }
  return items;
}

function isTopLevelAppMenuTemplate(template) {
  if (!Array.isArray(template) || template.length < 3 || template.length > 7) {
    return false;
  }
  let topCount = 0;
  for (const item of template) {
    if (item && (TOP_MENU_LABELS.has(item.label) || item.role === "fileMenu" || item.role === "viewMenu")) {
      topCount++;
    }
  }
  return topCount >= 2;
}

function hookElectronMenus() {
  try {
    const electron = require("electron");
    if (!electron) return;

    const Menu = electron.Menu;
    if (Menu && !Menu.__i18n_hooked) {
      if (typeof Menu.buildFromTemplate === "function") {
        const origBuildFromTemplate = Menu.buildFromTemplate;
        Menu.buildFromTemplate = function(template) {
          if (template && Array.isArray(template)) {
            const isAppMenu = isTopLevelAppMenuTemplate(template);
            translateMenuItems(template, isAppMenu);
          }
          return origBuildFromTemplate.call(this, template);
        };
      }

      if (typeof Menu.setApplicationMenu === "function") {
        const origSetAppMenu = Menu.setApplicationMenu;
        Menu.setApplicationMenu = function(menu) {
          if (menu && Array.isArray(menu.items)) {
            // 保留顶层 File/View/Help 原始英文键以便 addWslConnectMenu 等后续查找，只汉化子菜单内容
            translateMenuItems(menu.items, true);
          }
          return origSetAppMenu.call(this, menu);
        };
      }
      Menu.__i18n_hooked = true;
    }

    // Hook Tray.prototype.setContextMenu 以捕获动态智能体计数及异步插入的 WSL 菜单项
    const Tray = electron.Tray;
    if (Tray && Tray.prototype && !Tray.prototype.__i18n_hooked) {
      const origSetContextMenu = Tray.prototype.setContextMenu;
      Tray.prototype.setContextMenu = function(menu) {
        if (menu && Array.isArray(menu.items)) {
          translateMenuItems(menu.items, false);
        }
        return origSetContextMenu.call(this, menu);
      };
      Tray.prototype.__i18n_hooked = true;
    }

    // Hook 原生对话框
    if (electron.dialog && !electron.dialog.__i18n_hooked) {
      const origShowMessageBox = electron.dialog.showMessageBox;
      electron.dialog.showMessageBox = function(...args) {
        let opts = args[0];
        if (args.length >= 2 && typeof args[1] === "object") {
          opts = args[1];
        }
        if (opts && typeof opts === "object") {
          if (opts.title) opts.title = translateMenuString(opts.title);
          if (opts.message) opts.message = translateMenuString(opts.message);
          if (opts.detail) opts.detail = translateMenuString(opts.detail);
          if (opts.buttons && Array.isArray(opts.buttons)) {
            opts.buttons = opts.buttons.map(b => translateMenuString(b));
          }
        }
        return origShowMessageBox.apply(this, args);
      };

      const origShowOpenDialog = electron.dialog.showOpenDialog;
      electron.dialog.showOpenDialog = function(...args) {
        let opts = args[0];
        if (args.length >= 2 && typeof args[1] === "object") {
          opts = args[1];
        }
        if (opts && typeof opts === "object" && opts.title) {
          opts.title = translateMenuString(opts.title);
        }
        return origShowOpenDialog.apply(this, args);
      };

      const origShowErrorBox = electron.dialog.showErrorBox;
      electron.dialog.showErrorBox = function(title, content) {
        return origShowErrorBox.call(this, translateMenuString(title), translateMenuString(content));
      };

      electron.dialog.__i18n_hooked = true;
    }
  } catch (err) {
    console.error("[i18n] Failed to hook electron menus:", err);
  }
}

hookElectronMenus();

module.exports = {
  translateMenuString,
  translateMenuTemplate: translateMenuItems,
  hookElectronMenus
};
