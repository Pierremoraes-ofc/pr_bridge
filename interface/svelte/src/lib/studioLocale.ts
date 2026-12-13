
type Dictionary = Record<string, string>

const catalog: Record<string, Dictionary> = Object.fromEntries(
  Object.entries(import.meta.glob<Dictionary>('./studio-locales/*.json', { eager: true, import: 'default' }))
    .map(([path, dictionary]) => [path.split('/').pop()!.slice(0, -5), dictionary]),
)
const names: Dictionary = {
  inter: 'Inter', nunito: 'Nunito', 'space-grotesk': 'Space Grotesk',
  'jetbrains-mono': 'JetBrains Mono', arial: 'Arial',
  obtaizen_ui: 'Obtaizen',
}
const aliases: Dictionary = { 'pt-br': 'pt', ptbr: 'pt', al: 'sq', nb: 'no', 'zh-hant': 'zh-tw', 'zh-hans': 'zh' }

export function studioLanguage(locale: unknown) {
  const key = typeof locale === 'string' ? locale.toLowerCase().replace(/_/g, '-') : 'en'
  const preferred = aliases[key] || key
  if (catalog[preferred]) return preferred
  const base = preferred.split('-')[0]
  return catalog[base] ? base : 'en'
}

export function studioTranslator(locale: unknown) {
  const dictionary = catalog[studioLanguage(locale)]

  return (id: string): string => {
    const direct = dictionary[id] || catalog.en[id] || names[id]
    if (direct) return direct
    if (id.includes(' ')) return id.split(' ').map(word => dictionary[word] || catalog.en[word] || word).join(' · ')
    return id
  }
}
