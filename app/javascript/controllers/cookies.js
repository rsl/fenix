// Kit cookies live one year, site-wide, lax — the server reads the same
// names. Values encode on write and decode on read; a missing or
// undecodable cookie reads as null.
export function writeCookie(name, value) {
  document.cookie = `${name}=${encodeURIComponent(value)}; path=/; max-age=31536000; samesite=lax`
}

export function readCookie(name) {
  const prefix = `${name}=`
  const entry = document.cookie.split('; ').find((pair) => pair.startsWith(prefix))
  if (!entry) return null

  try {
    return decodeURIComponent(entry.slice(prefix.length))
  } catch {
    return null
  }
}
