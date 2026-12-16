/**
 * Builds a case-insensitive contains pattern and escapes LIKE wildcards in the text.
 */
export function containsPattern(search: string): string {
  return `%${search.replace(/[\\%_]/g, (character) => `\\${character}`)}%`;
}
