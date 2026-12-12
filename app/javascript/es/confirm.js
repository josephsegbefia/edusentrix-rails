/**
 * Premium action confirmation — replaces window.confirm / native Turbo alerts.
 *
 * Options:
 *   title, message, detail, confirmLabel, cancelLabel, destructive
 *
 * Element dataset (from forms/links/submitters):
 *   data-turbo-confirm           → message
 *   data-confirm-title
 *   data-confirm-detail
 *   data-confirm-button
 *   data-confirm-cancel
 *   data-confirm-destructive     → "true"
 */
export function confirmAction(messageOrOptions = {}, element = null, submitter = null) {
  // Turbo method-override builds a synthetic form and may drop link dataset attrs.
  const source = submitter || element || window.__esConfirmSource || null
  const options = normalizeOptions(messageOrOptions, element, source)
  const host = document.querySelector("[data-controller~='app-confirm']")

  if (host && typeof window.EduSentrix?.confirm === "function") {
    return window.EduSentrix.confirm(options)
  }

  // Fallback only if the host is not mounted (e.g. bare layouts).
  return Promise.resolve(window.confirm([options.title, options.message, options.detail].filter(Boolean).join("\n\n")))
}

export function installTurboConfirm() {
  const Turbo = window.Turbo
  if (!Turbo?.config?.forms) return

  if (!window.__esConfirmSourceCapture) {
    window.__esConfirmSourceCapture = true
    document.addEventListener(
      "click",
      (event) => {
        const node = event.target?.closest?.("[data-turbo-confirm], [data-confirm-title]")
        window.__esConfirmSource = node || null
      },
      true
    )
  }

  Turbo.config.forms.confirm = (message, element, submitter) =>
    confirmAction(message, element, submitter || window.__esConfirmSource)
}

function normalizeOptions(messageOrOptions, element, submitter) {
  const fromElement = {
    ...readElementOptions(element),
    ...readElementOptions(submitter)
  }

  if (typeof messageOrOptions === "string") {
    return {
      title: fromElement.title || defaultTitle(fromElement.destructive),
      message: messageOrOptions || fromElement.message || "Are you sure you want to continue?",
      detail: fromElement.detail || "",
      confirmLabel: fromElement.confirmLabel || (fromElement.destructive ? "Confirm" : "Continue"),
      cancelLabel: fromElement.cancelLabel || "Cancel",
      destructive: fromElement.destructive
    }
  }

  return {
    title: messageOrOptions.title || fromElement.title || defaultTitle(messageOrOptions.destructive || fromElement.destructive),
    message: messageOrOptions.message || fromElement.message || "Are you sure you want to continue?",
    detail: messageOrOptions.detail || fromElement.detail || "",
    confirmLabel: messageOrOptions.confirmLabel || messageOrOptions.confirm_label || fromElement.confirmLabel || "Confirm",
    cancelLabel: messageOrOptions.cancelLabel || messageOrOptions.cancel_label || fromElement.cancelLabel || "Cancel",
    destructive: Boolean(messageOrOptions.destructive || fromElement.destructive)
  }
}

function readElementOptions(element) {
  const node = element?.dataset ? element : null
  if (!node) return {}

  const destructive =
    node.dataset.confirmDestructive === "true" ||
    node.dataset.turboConfirmDestructive === "true" ||
    node.classList?.contains("es-btn--danger")

  return {
    title: node.dataset.confirmTitle || "",
    message: node.dataset.turboConfirm || node.dataset.confirm || "",
    detail: node.dataset.confirmDetail || "",
    confirmLabel: node.dataset.confirmButton || node.dataset.confirmLabel || "",
    cancelLabel: node.dataset.confirmCancel || "",
    destructive
  }
}

function defaultTitle(destructive) {
  return destructive ? "Please confirm" : "Confirm this action"
}
