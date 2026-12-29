export function putInPath(obj, pathExpr, value) {
  if (!pathExpr || typeof pathExpr !== 'string') {
    return;
  }

  const tokens = pathExpr
    .replace(/(\[\d*\])/g, '.$1')
    .split('.')
    .map((t) => t.trim())
    .filter(Boolean);

  let current = obj;
  for (let i = 0; i < tokens.length; i++) {
    const token = tokens[i];
    if (i === tokens.length - 1) {
      current[token] = value;
    } else {
      if (!current[token]) {
        if (tokens[i + 1].startsWith('[') && tokens[i + 1].endsWith(']')) {
          current[token] = [];
        } else if (!Array.isArray(current) || !token.startsWith('[') || !token.endsWith(']')) {
          current[token] = {};
        }
      }

      if (Array.isArray(current) && token.startsWith('[') && token.endsWith(']')) {
        const index = parseInt(token.slice(1, -1), 10);
        if (!current[index]) {
          current[index] = {};
        }
        current = current[index];
      } else {
        current = current[token];
      }
    }
  }
}