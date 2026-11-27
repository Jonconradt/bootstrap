const copyButton = document.querySelector("[data-copy-target]");
const toast = document.querySelector(".copy-toast");

if (copyButton) {
  copyButton.addEventListener("click", async () => {
    const target = document.getElementById(copyButton.dataset.copyTarget);
    if (!target) return;

    try {
      await navigator.clipboard.writeText(target.textContent);
    } catch {
      const textarea = document.createElement("textarea");
      textarea.value = target.textContent;
      textarea.style.position = "fixed";
      textarea.style.opacity = "0";
      document.body.appendChild(textarea);
      textarea.select();
      document.execCommand("copy");
      textarea.remove();
    }

    const label = copyButton.querySelector("span");
    label.textContent = "Copied";
    toast.classList.add("visible");
    window.setTimeout(() => {
      label.textContent = "Copy command";
      toast.classList.remove("visible");
    }, 1800);
  });
}
