import { Controller } from '@hotwired/stimulus'

// The lightbox's live path: any element carrying data-lightbox-url opens
// the dialog — the capture-phase listener runs before Turbo's link
// handling, so rail rows keep their href as the no-JS fallback. The
// fragment comes from the server (the record is the truth); ESC is the
// dialog element's own; backdrop click closes. Arrow keys, the on-pane
// buttons, and horizontal swipe step through the open-time collection of
// data-lightbox-url elements in DOM order — a browsing index only; every
// pane still loads from the record.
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
    // The lightbox is URL-addressable: open writes ?run=<id>, close
    // clears it — a reload reopens the same run (content re-fetched from
    // the record; the URL is the address, never client truth).
    this.onDialogClose = () => {
      const url = new URL(window.location.href)
      url.searchParams.delete('run')
      window.history.replaceState({}, '', url)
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
    this.element.addEventListener('click', this.onDialogClick)
    this.element.addEventListener('close', this.onDialogClose)
    this.element.addEventListener('pointerdown', this.onPointerDown)
    this.element.addEventListener('pointerup', this.onPointerUp)
    const runId = new URLSearchParams(window.location.search).get('run')
    if (runId) this.open(`/runs/${ runId }/lightbox`)
  }

  close() {
    this.element.close()
  }

  disconnect() {
    document.removeEventListener('click', this.onCaptureClick, true)
    document.removeEventListener('keydown', this.onKeyDown)
    this.element.removeEventListener('click', this.onDialogClick)
    this.element.removeEventListener('close', this.onDialogClose)
    this.element.removeEventListener('pointerdown', this.onPointerDown)
    this.element.removeEventListener('pointerup', this.onPointerUp)
  }

  async open(url) {
    this.urls = [...document.querySelectorAll('[data-lightbox-url]')].map((el) => el.dataset.lightboxUrl)
    this.index = this.urls.indexOf(url)
    const address = new URL(window.location.href)
    address.searchParams.set('run', url.match(/\/runs\/(\d+)\/lightbox/)[1])
    window.history.replaceState({}, '', address)
    await this.show(url)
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

  async show(url) {
    const response = await fetch(url, { headers: { accept: 'text/html' } })
    if (!response.ok) return
    const [stage, sidebar] = await this.split(response)
    this.stageTarget.innerHTML = stage
    this.sidebarTarget.innerHTML = sidebar
    this.element.showModal()
    this.updateNav()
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
