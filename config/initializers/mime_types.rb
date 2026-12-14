# The lightbox embed is a format of the run view, not a second route —
# an HTML fragment wearing its own name. The walking dialog fetches
# /t2i/runs/:id.lightbox; the same address without the format is the
# full page.
Mime::Type.register_alias "text/html", :lightbox
