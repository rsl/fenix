import { Controller } from '@hotwired/stimulus'

// The lightbox's live path: any element carrying data-lightbox-url opens
// the dialog — the capture-phase listener runs before Turbo's link
// handling, so rail rows keep their href as the no-JS fallback. The
// fragment comes from the server (the record is the truth); ESC is the
// dialog element's own; backdrop click closes. Arrow keys, the on-pane
// buttons, and horizontal swipe on the viewer step through the FULL run
// history — a pointer sequence touching the sidebar is a selection
// gesture, never a step. Each fragment stamps its literal newer/older
// neighbors, so the walk runs
// end to end regardless of what the page's rail shows. Every pane still
// loads from the record.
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
    // Swipes step the walk only from the viewer — a pointer sequence
    // touching the sidebar is drag-selecting its facts, so it must
    // neither navigate away nor clear the selection.
    this.onPointerDown = (event) => {
      if (event.target.closest('.kit-lightbox-sidebar')) {
        this.swipeStartX = undefined
        return
      }
      this.swipeStartX = event.clientX
    }
    this.onPointerUp = (event) => {
      if (this.swipeStartX === undefined) return
      const delta = event.clientX - this.swipeStartX
      this.swipeStartX = undefined
      if (event.target.closest('.kit-lightbox-sidebar')) return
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
    // A selection made on the form before opening paints its overlay
    // above the dialog's backdrop (iOS) — clear it so the viewer is clean.
    window.getSelection()?.removeAllRanges()
    await this.show(url, { push: push })
  }

  // Step toward the newest run — the fragment's stamped newer neighbor.
  previous() {
    const target = this.navTarget('lightboxPrevId')
    if (target) this.show(this.fragmentUrl(target))
    this.blurTapped()
  }

  // Step toward the oldest run — the fragment's stamped older neighbor.
  next() {
    const target = this.navTarget('lightboxNextId')
    if (target) this.show(this.fragmentUrl(target))
    this.blurTapped()
  }

  // iPadOS keeps a focus ring on the tapped arrow long after the tap —
  // the button never needs focus again (stepping is click/keys/swipe),
  // so drop it outright.
  blurTapped() {
    if (document.activeElement instanceof HTMLElement) document.activeElement.blur()
  }

  async show(url, { push: push = true } = {}) {
    // A stale selection overlay paints above the backdrop even mid-walk
    // (iOS) — clear it on every pane, not just the open.
    window.getSelection()?.removeAllRanges()
    const response = await fetch(url, { headers: { accept: 'text/html' } })
    if (!response.ok) return
    const [stage, sidebar] = await this.split(response)
    this.stageTarget.innerHTML = stage
    this.sidebarTarget.innerHTML = sidebar
    this.retryStageImage()
    this.currentRunId = this.runIdFromFragmentUrl(url)
    // The address is the run view — but only a real run id may reach
    // history. An unparseable url never pushes /t2i/runs/undefined; the
    // workspace address stands in (a failed replace, not a broken entry).
    if (this.currentRunId) {
      const address = `/t2i/runs/${ this.currentRunId }`
      if (push) {
        window.history.pushState({}, '', address)
      } else {
        window.history.replaceState({}, '', address)
      }
    }
    this.element.showModal()
    // showModal() auto-focuses the dialog's first focusable element —
    // the prev arrow — and iPadOS paints its ring immediately. Nothing
    // inside the dialog needs standing focus; drop it on open too.
    this.blurTapped()
    this.updateNav()
  }

  // A dropped fetch of the multi-MB PNG (tailnet blips — RSL's "random
  // missing images") leaves iOS's broken-image mark, and iOS never
  // retries. One self-heal: on error, refetch the same src once after a
  // beat; a second failure means the blob is really gone and stays shown.
  retryStageImage() {
    const image = this.stageTarget.querySelector('img.kit-lightbox-image')
    if (!image) return

    image.addEventListener('error', () => {
      if (image.dataset.retried) return

      image.dataset.retried = '1'
      setTimeout(() => { image.src = `${ image.src }?r=1` }, 400)
    }, { once: true })
  }

  // The run id from the browser's address — /t2i/runs/N is the run view.
  runIdFromAddress() {
    return this.runIdFromPath(window.location.pathname)
  }

  runIdFromFragmentUrl(url) {
    return this.runIdFromPath(new URL(url, window.location.origin).pathname)
  }

  // The .lightbox format suffix rides fragment urls; the address itself
  // never carries it. Both shapes parse — a mismatch here pushed
  // /t2i/runs/undefined into history (the RecordNotFound RSL hit).
  runIdFromPath(path) {
    return path.match(/^\/t2i\/runs\/(\d+)(?:\.lightbox)?$/)?.[1]
  }

  // The embed address of a run — the fragment format of the run view.
  fragmentUrl(runId) {
    return `/t2i/runs/${ runId }.lightbox`
  }

  // The walk's ends come from the fragment's stamped neighbors — the
  // record is the boundary, not the page. nil (an end) disables the
  // button; the nullish default keeps a pre-fragment dialog inert.
  updateNav() {
    const prev = this.element.querySelector('.kit-lightbox-nav-prev')
    const next = this.element.querySelector('.kit-lightbox-nav-next')
    prev.disabled = !this.navTarget('lightboxPrevId')
    next.disabled = !this.navTarget('lightboxNextId')
  }

  navTarget(attribute) {
    return this.sidebarTarget.firstElementChild?.dataset[attribute] ?? null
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
