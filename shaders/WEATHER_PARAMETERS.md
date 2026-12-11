# 雨天 / 积水可调参数

脚本：`scripts/rain_weather.gd`
Shader：`shaders/rain.gdshader`、`shaders/puddle.gdshader`

## 雨

| 参数 | 范围 | 默认 | 效果 |
|---|---:|---:|---|
| `rain_thickness` | 0.01 ~ 0.5 | 0.075 | 雨丝粗细 |
| `rain_density` | 0.0 ~ 1.5 | 0.8 | 雨丝密度 |
| `rain_angle_degrees` | -60 ~ 60 | 18 | 雨丝倾斜角度 |
| `rain_brightness` | 0.2 ~ 3.0 | 1.0 | 雨丝明度 |
| `rain_color` | Color | 淡蓝 | 雨丝颜色 |

## 积水

| 参数 | 范围 | 默认 | 效果 |
|---|---:|---:|---|
| `puddle_scale` | 30 ~ 220 | 72 | 积水块大小 |
| `reflection_strength` | 0.0 ~ 2.0 | 1.0 | 水面反射强度 |
| `shape_variation` | 0.0 ~ 1.5 | 0.08 | 积水形状扭曲程度 |
| `size_random` | 0.0 ~ 1.5 | 0.15 | 积水大小随机变化 |
| `puddle_brightness` | 0.2 ~ 2.0 | 1.0 | 积水明度 |
| `ripple_strength` | 0.0 ~ 2.0 | 1.0 | 水波强度 |
| `ripple_size` | 0.25 ~ 2.5 | 1.0 | 水波扩散范围 |
| `water_color` | Color | 深蓝 | 水体颜色 |
| `rim_color` | Color | 青色 | 边缘/反射颜色 |

## 颜色与后期

F1 面板提供：

- 雨色 RGB 选择器
- 水色 RGB 选择器
- 边缘色 RGB 选择器
- 场景亮度、对比、饱和度、色相滑条

## 使用方式

F1 面板中的「保存默认」会把当前天气、颜色和场景调色参数保存到：

`user://level_weather.cfg`

保存位置按关卡区分，例如 `level_7`。下次进入同一关会自动读取。

这些参数已作为 `@export` 暴露在 `RainWeather` 节点上。

如果手动把 `RainWeather` 添加到场景，可以在检查器中直接调整，运行中修改会实时更新 Shader。

默认值对应：

- 稀疏积水
- 轻微反射
- 细小扩散水波
- 柔和雨丝
