
export const tabs = [
  'general', 'notify', 'progress', 'context', 'menu', 'radial', 'target', 'interact',
  'bubble', 'input', 'alert', 'metadata', 'textui', 'skill',
] as const

export const layoutTab: Record<string, string> = {
  notify: 'notify', progress: 'progressBar', context: 'registerContext', menu: 'registerMenu',
  input: 'inputDialog', alert: 'alertDialog', metadata: 'metadata', textui: 'showTextUI', skill: 'skillCheck',
}

export const layoutOptions: Record<string, string[]> = {
  registerContext: ['left','right'], registerMenu: ['left','right'], metadata: ['left','right'],
  alertDialog: ['left','center','right'], inputDialog: ['left','center','right'],
  notify: ['top-left','top-center','top-right','center-left','center-right','bottom-left','bottom-center','bottom-right'],
  progressBar: ['top-center','center','bottom-center'], skillCheck: ['top-center','bottom-center'],
  showTextUI: ['left-center','right-center','top-center','bottom-center'],
}

export function positionLabel(translate: (key: string) => string, position: string) {
  return position.split('-').map(translate).join(' · ')
}

type Section = [string, string[]]
export const sections: Record<string, Section[]> = {
  target: [
    ['reticle', ['eyeIcon','eyeColor','eyeSize','eyeScale','x','y','scale']],
    ['options', ['optionsY','offsetX','width','height','fontSize','color','hoverColor','background','hoverBackground','backgroundOpacity','backgroundFade']],
    ['markers', ['markerIcon','markerTargetIcon','markerChangeOnTarget','markerColor','markerHoverColor','markerOpacity','markerDistance','markerSize','markerScale','markerTargetScale']],
    ['effects', ['markerEffect','markerEffectSpeed','markerEffectStrength']],
    ['behavior', ['wallDetection','wallRayFlags']],
  ],
  interact: [
    ['appearance', ['style','scale','pinSize','keySize','bulletSize','optionWidth','optionHeight','optionGap']],
    ['typography', ['fontFamily','fontSize','fontBold','keyBold','iconBold','textOutline','textOutlineColor','textOutlineWidth','iconOutline','iconOutlineColor','iconOutlineWidth']],
    ['colors', ['pinColor','pinOpacity','keyColor','keyOpacity','selectedColor','selectedOpacity','unselectedColor','unselectedOpacity','textColor','textOpacity','backgroundOpacity']],
    ['secondary', ['secondaryColor','secondaryOpacity','keySecondaryColor','keySecondaryOpacity','selectedSecondaryColor','selectedSecondaryOpacity','unselectedSecondaryColor','unselectedSecondaryOpacity']],
    ['clean', ['cleanKeySize','cleanTextColor','cleanHighlightColor','cleanIconColor','cleanKeyColor','cleanKeyTextColor','cleanBackgroundColor','cleanBackgroundOpacity']],
    ['perspective', ['perspectiveEnabled','perspectiveMaxAngle','perspectiveSensitivity','perspectiveDistance','perspectiveSmoothing']],
    ['behavior', ['showUI','wallDetection','wallRayFlags','disableOnDeath','disableOnNuiFocus','disableInVehicle','disableWhenCuffed']],
  ],
  bubble: [
    ['colors', ['background','backgroundOpacity','border','borderOpacity','text']],
    ['appearance', ['minWidth','maxWidth','borderWidth','radius','tailSize','fontSize','titleSize']],
  ],
}

export const fieldLabels: Record<string, string> = {
  eyeIcon:'icon', eyeColor:'color', eyeSize:'size', eyeScale:'scale',
  x:'position x', y:'position y', scale:'overall scale',
  optionsY:'position y', offsetX:'offset x', width:'width', height:'height',
  fontSize:'font size', color:'text color', hoverColor:'hover color',
  background:'background color', hoverBackground:'hover background', backgroundOpacity:'background opacity',
  backgroundFade:'background fade', markerIcon:'idle icon', markerTargetIcon:'active icon',
  markerChangeOnTarget:'changeOnTarget', markerColor:'idle color', markerHoverColor:'active color',
  markerOpacity:'idle opacity', markerDistance:'distance', markerSize:'size',
  markerScale:'idle scale', markerTargetScale:'active scale',
  markerEffect:'animation', markerEffectSpeed:'period', markerEffectStrength:'strength',
  wallDetection:'walls', wallRayFlags:'rayFlags',
  style:'model', pinSize:'pin size', keySize:'key size', bulletSize:'bullet size',
  optionWidth:'option width', optionHeight:'option height', optionGap:'option gap',
  fontFamily:'font', fontBold:'text bold', keyBold:'key bold', iconBold:'icon bold',
  textOutline:'text outline', textOutlineColor:'text outline color', textOutlineWidth:'text outline width',
  iconOutline:'icon outline', iconOutlineColor:'icon outline color', iconOutlineWidth:'icon outline width',
  pinColor:'pin color', pinOpacity:'pin opacity', keyColor:'key color', keyOpacity:'key opacity',
  selectedColor:'selected color', selectedOpacity:'selected opacity', unselectedColor:'unselected color',
  unselectedOpacity:'unselected opacity', textColor:'text color', textOpacity:'text opacity',
  secondaryColor:'default color', secondaryOpacity:'default opacity',
  keySecondaryColor:'key color', keySecondaryOpacity:'key opacity',
  selectedSecondaryColor:'selected color', selectedSecondaryOpacity:'selected opacity',
  unselectedSecondaryColor:'unselected color', unselectedSecondaryOpacity:'unselected opacity',
  cleanKeySize:'key size', cleanTextColor:'text color', cleanHighlightColor:'selected text color',
  cleanIconColor:'icon color', cleanKeyColor:'key color', cleanKeyTextColor:'key text color',
  cleanBackgroundColor:'background color', cleanBackgroundOpacity:'background opacity',
  perspectiveEnabled:'enabled', perspectiveMaxAngle:'max angle', perspectiveSensitivity:'sensitivity',
  perspectiveDistance:'depth', perspectiveSmoothing:'smoothing', showUI:'showUI',
  disableOnDeath:'disableOnDeath', disableOnNuiFocus:'disableOnNuiFocus',
  disableInVehicle:'disableInVehicle', disableWhenCuffed:'disableWhenCuffed',
  border:'border color', borderOpacity:'border opacity', text:'text color',
  minWidth:'min width', maxWidth:'max width', borderWidth:'border width', radius:'radius',
  tailSize:'tail size', titleSize:'title size',
}

export const fieldChoices: Record<string, string> = {
  eyeIcon: 'eyeIcons', markerIcon: 'markerIcons', markerTargetIcon: 'markerIcons',
  markerEffect: 'markerEffects', style: 'interactStyles', fontFamily: 'interactFonts',
}
export const styleGlyphs: Record<string, string> = {
  clean: 'dash-lg', blue_circle: 'circle', green_square: 'square', glitch: 'activity',
  obtaizen_ui: 'layers', circle: 'circle', 'record-circle': 'record-circle', crosshair: 'crosshair',
  bullseye: 'bullseye', 'geo-alt-fill': 'geo-alt-fill', 'cursor-fill': 'cursor-fill', diamond: 'diamond',
}

export function iconIsValid(value: string) {
  return value.length <= 96 && /^(?:bi bi-|fa-(?:solid|regular|brands) fa-)[a-z\d][a-z\d-]*$/i.test(value.trim())
}

export function fieldUnit(key: string) {
  if (key === 'x' || key === 'y' || key === 'optionsY' || key.endsWith('Opacity') || key === 'backgroundFade') return '%'
  if (key.endsWith('Scale') || key === 'scale' || key === 'perspectiveSensitivity' || key === 'markerEffectStrength') return '×'
  if (key === 'markerEffectSpeed') return 's'
  if (key === 'markerDistance') return 'm'
  if (key === 'perspectiveSmoothing') return 'ms'
  if (key === 'perspectiveMaxAngle') return '°'
  return key === 'wallRayFlags' ? '' : 'px'
}
