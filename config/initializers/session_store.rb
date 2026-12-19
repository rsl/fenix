# The session cookie must survive iPadOS Safari's app-close purge: a
# session cookie (no Max-Age) dies every time Safari is swiped away or
# memory-purged, and the draft token (session[:t2i_draft_token]) dies
# with it — the visitor returns to a blank form. expire_after makes the
# cookie persistent; the session store itself is unchanged. Same default
# key Rails generates, so existing sessions carry over.
Rails.application.config.session_store :cookie_store,
  key: '_fenix_session',
  expire_after: 90.days
