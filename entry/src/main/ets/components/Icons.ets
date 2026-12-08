/**
 * 图标资源集中映射。
 * SVG 图标在编译期必须以 $r('app.media.xxx') 字面量引用，无法用字符串拼接；
 * 而设备/场景/指标图标名来自数据层（如 'moon'、'ic_ac'），因此统一在此转换为 Resource。
 * 说明：图标颜色由调用方 Image.fillColor() 决定（SVG 为 fill=currentColor 语义）。
 */

export function iconByName(name: string): Resource {
  let key = name;
  if (!key.startsWith('ic_')) {
    key = 'ic_' + key;
  }
  switch (key) {
    case 'ic_nav_home':
      return $r('app.media.ic_nav_home');
    case 'ic_nav_rules':
      return $r('app.media.ic_nav_rules');
    case 'ic_nav_scenario':
      return $r('app.media.ic_nav_scenario');
    case 'ic_nav_logs':
      return $r('app.media.ic_nav_logs');
    case 'ic_nav_about':
      return $r('app.media.ic_nav_about');
    case 'ic_light':
      return $r('app.media.ic_light');
    case 'ic_ac':
      return $r('app.media.ic_ac');
    case 'ic_curtain':
      return $r('app.media.ic_curtain');
    case 'ic_humidifier':
      return $r('app.media.ic_humidifier');
    case 'ic_purifier':
      return $r('app.media.ic_purifier');
    case 'ic_thermo':
      return $r('app.media.ic_thermo');
    case 'ic_humidity':
      return $r('app.media.ic_humidity');
    case 'ic_lux':
      return $r('app.media.ic_lux');
    case 'ic_pm25':
      return $r('app.media.ic_pm25');
    case 'ic_plus':
      return $r('app.media.ic_plus');
    case 'ic_edit':
      return $r('app.media.ic_edit');
    case 'ic_trash':
      return $r('app.media.ic_trash');
    case 'ic_play':
      return $r('app.media.ic_play');
    case 'ic_refresh':
      return $r('app.media.ic_refresh');
    case 'ic_check':
      return $r('app.media.ic_check');
    case 'ic_close':
      return $r('app.media.ic_close');
    case 'ic_warning':
      return $r('app.media.ic_warning');
    case 'ic_chevron':
      return $r('app.media.ic_chevron');
    case 'ic_settings':
      return $r('app.media.ic_settings');
    case 'ic_moon':
      return $r('app.media.ic_moon');
    case 'ic_sun':
      return $r('app.media.ic_sun');
    case 'ic_spark':
      return $r('app.media.ic_spark');
    case 'ic_database':
      return $r('app.media.ic_database');
    case 'ic_timer':
      return $r('app.media.ic_timer');
    case 'ic_filter':
      return $r('app.media.ic_filter');
    case 'ic_arrow_left':
      return $r('app.media.ic_arrow_left');
    case 'ic_zap':
      return $r('app.media.ic_zap');
    case 'ic_device':
      return $r('app.media.ic_device');
    case 'ic_more':
      return $r('app.media.ic_more');
    case 'ic_target':
      return $r('app.media.ic_target');
    case 'ic_clock':
      return $r('app.media.ic_clock');
    case 'ic_leaf':
      return $r('app.media.ic_leaf');
    default:
      return $r('app.media.ic_spark');
  }
}
