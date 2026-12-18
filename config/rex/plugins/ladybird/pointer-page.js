// Runs in the page after react-grab is loaded (see ladybird-pointer.mjs).
// Turns each selection into a record on window.__lbq, which the bridge drains
// over the devtools connection. The bridge then asks for the comment in Rex's
// own prompt and sends reference and comment to the agent together.
// Nothing here touches the network.
(() => {
  try {
    if (window.__lbp) return;
    window.__lbp = 1;
    const api = window.__REACT_GRAB__;
    if (!api) return;
    const queue = (window.__lbq = []);

    // Ladybird has no clipboard for react-grab to write to, so its copy step
    // would end in an error label. Report success for react-grab's own hidden
    // textarea; every other execCommand goes to the browser untouched.
    const nativeExec = document.execCommand ? document.execCommand.bind(document) : null;
    document.execCommand = function (command, ...rest) {
      if (command === "copy") {
        const el = document.activeElement;
        if (el && el.tagName === "TEXTAREA" && el.style.left === "-9999px") return true;
      }
      return nativeExec ? nativeExec(command, ...rest) : false;
    };

    // The comment is asked for in Rex, not in an input on the page, so react-grab's
    // own inline prompt (enter on a hovered element) is removed. A click selects.
    api.unregisterPlugin("comment");
    api.registerPlugin({
      name: "rex-agent",
      hooks: {
        // "Copying" an element is what selecting one means here; the content
        // is react-grab's reference: the element and its component stack.
        onCopySuccess: (elements, content) => {
          queue.push({ type: "pick", raw: content, url: location.href, title: document.title });
        },
      },
    });
  } catch (error) {
    window.__lbpError = String((error && error.message) || error);
  }
})();
