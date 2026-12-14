import { Controller } from '@hotwired/stimulus'

// The lightbox's live path: any element carrying data-lightbox-url opens
// the dialog — the capture-phase listener runs before Turbo's link
// handling, so rail rows keep their href as the no-JS fallback. The
// fragment comes from the server (the record is the truth); ESC is the
// dialog element's own; backdrop click closes. Arrow keys, the on-pane
// buttons, and horizontal swipe step through the open-time collection of
// data-lightbox-url elements in DOM order — a browsing index only; every
// pane still loads from the record.
//
// The address is the run view: /t2i/runs/:id IS the lightbox. A
// user-initiated open or step pushes that address, so the back button
// closes (and walks back through viewed runs); a close replaces back to
// /t2i; popstate syncs the dialog with whatever address the history
// lands on. A cold load of a run's address opens the same view the rail
// opens. replaceState only — the URL is the address, never client truth.
export default class extends Controller {
  connect() {
    this.onCaptureClick = (event) => {
      const trigger = event.target.closest('[data-lightbox-url]')
      if (!trigger) return
      event.preventDefault()
      event.stopPropagation()
      this.open(trigger.dataset.lightboxUrl)
    }
    this.onDialogClick = (event) => {
      if (event.target === this.element) this.element.close()
    }
    this.onDialogClose = () => {
      this.currentRunId = undefined
      // The run entry stays in history (back from the workspace re-opens
      // the view via popstate); the closed state gets the workspace
      // address without adding an entry.
      window.history.replaceState({}, '', '/t2i')
    }
    this.onPopState = () => {
      const runId = this.runIdFromAddress()
      if (runId && runId !== this.currentRunId) {
        this.open(this.fragmentUrl(runId), { push: false })
      } else if (!runId && this.element.open) {
        this.element.close()
      }
    }
    this.onKeyDown = (event) => {
      // Document-level (chimera's shape): focus may sit anywhere once the
      // dialog is open — the guard, not the focus target, gates stepping.
      if (!this.element.open) return
      if (event.key === 'ArrowLeft') { event.preventDefault(); this.previous() }
      if (event.key === 'ArrowRight') { event.preventDefault(); this.next() }
    }
    this.onPointerDown = (event) => { this.swipeStartX = event.clientX }
    this.onPointerUp = (event) => {
      if (this.swipeStartX === undefined) return
      const delta = event.clientX - this.swipeStartX
      this.swipeStartX = undefined
      if (delta > 50) this.previous()
      if (delta < -50) this.next()
    }
    document.addEventListener('click', this.onCaptureClick, true)
    document.addEventListener('keydown', this.onKeyDown)
    window.addEventListener('popstate', this.onPopState)
    this.element.addEventListener('click', this.onDialogClick)
    this.element.addEventListener('close', this.onDialogClose)
    this.element.addEventListener('pointerdown', this.onPointerDown)
    this.element.addEventListener('pointerup', this.onPointerUp)
    const runId = this.runIdFromAddress()
    if (runId) this.open(this.fragmentUrl(runId), { push: false })
  }

  close() {
    this.element.close()
  }

  disconnect() {
    document.removeEventListener('click', this.onCaptureClick, true)
    document.removeEventListener('keydown', this.onKeyDown)
    window.removeEventListener('popstate', this.onPopState)
    this.element.removeEventListener('click', this.onDialogClick)
    this.element.removeEventListener('close', this.onDialogClose)
    this.element.removeEventListener('pointerdown', this.onPointerDown)
    this.element.removeEventListener('pointerup', this.onPointerUp)
  }

  async open(url, { push: push = true } = {}) {
    this.urls = [...document.querySelectorAll('[data-lightbox-url]')].map((el) => el.dataset.lightboxUrl)
    this.index = this.urls.indexOf(url)
    await this.show(url, { push: push })
  }

  previous() {
    if (this.index <= 0) return
    this.index -= 1
    this.show(this.urls[this.index])
  }

  next() {
    if (this.index >= this.urls.length - 1) return
    this.index += 1
    this.show(this.urls[this.index])
  }

  async show(url, { push: push = true } = {}) {
    const response = await fetch(url, { headers: { accept: 'text/html' } })
    if (!response.ok) return
    const [stage, sidebar] = await this.split(response)
    this.stageTarget.innerHTML = stage
    this.sidebarTarget.innerHTML = sidebar
    this.currentRunId = this.runIdFromFragmentUrl(url)
    const address = `/t2i/runs/${ this.currentRunId }`
    if (push) {
      window.history.pushState({}, '', address)
    } else {
      window.history.replaceState({}, '', address)
    }
    this.element.showModal()
    this.updateNav()
  }

  // The run id from the browser's address — /t2i/runs/N is the run view.
  runIdFromAddress() {
    return this.runIdFromPath(window.location.pathname)
  }

  runIdFromFragmentUrl(url) {
    return this.runIdFromPath(new URL(url, window.location.origin).pathname)
  }

  runIdFromPath(path) {
    return path.match(/^\/t2i\/runs\/(\d+)$/)?.[1]
  }

  // The embed address of a run — the fragment format of the run view.
  fragmentUrl(runId) {
    return `/t2i/runs/${ runId }.lightbox`
  }

  // The walk clamps at the rail's own ends — no wrap. An off-rail id
  // (index -1) can only step forward into the rail's newest.
  updateNav() {
    const prev = this.element.querySelector('.kit-lightbox-nav-prev')
    const next = this.element.querySelector('.kit-lightbox-nav-next')
    prev.disabled = this.index <= 0
    next.disabled = this.index >= this.urls.length - 1
  }

  // The fragment is stage markup then sidebar markup; the split marker
  // keeps the two panes fed from one request.
  async split(response) {
    const html = await response.text()
    const marker = html.indexOf('<!-- sidebar -->')
    return [html.slice(0, marker), html.slice(marker)]
  }

  get stageTarget() {
    return this.element.querySelector('[data-kit--lightbox-target=stage]')
  }

  get sidebarTarget() {
    return this.element.querySelector('[data-kit--lightbox-target=sidebar]')
  }
}
