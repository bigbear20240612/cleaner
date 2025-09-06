# 智能磁盘管家 - 设计规范文档 (DRD)

## 1. 设计系统规范

### 1.1 设计理念

**"Clean Intelligence"** - 清洁智能化设计
- **核心原则:** 简约而不简单，内容优先，功能清晰
- **设计哲学:** 融合Adobe专业设计语言与Windows用户习惯
- **视觉目标:** 让复杂的磁盘管理变得直观、安全、高效

### 1.2 色彩系统

#### 主色调系统
```css
:root {
  /* 基础白色 */
  --color-white: #FFFFFF;
  --color-background: #F8F9FA;
  --color-surface: #F1F3F4;
  
  /* 中性灰色 */
  --color-text-primary: #343A40;
  --color-text-secondary: #6C757D;
  --color-text-tertiary: #ADB5BD;
  --color-border: #E9ECEF;
  --color-border-light: #F1F3F4;
}
```

#### 品牌色彩
```css
:root {
  /* 品牌蓝色 */
  --color-primary: #0078D4;
  --color-primary-hover: #106EBE;
  --color-primary-light: #E3F2FD;
  
  /* 功能色彩 */
  --color-success: #107C10;
  --color-success-light: #F1F8E9;
  --color-warning: #FFB900;
  --color-warning-light: #FFF8E1;
  --color-danger: #D13438;
  --color-danger-light: #FFEBEE;
}
```

#### 数据可视化色彩
```css
:root {
  /* 图表色彩 */
  --color-chart-1: #4CAF50;  /* 绿色 - 安全文件 */
  --color-chart-2: #2196F3;  /* 蓝色 - 普通文件 */
  --color-chart-3: #FF9800;  /* 橙色 - 大文件 */
  --color-chart-4: #9C27B0;  /* 紫色 - 系统文件 */
  --color-chart-5: #F44336;  /* 红色 - 临时文件 */
  
  /* 渐变色彩 */
  --gradient-primary: linear-gradient(135deg, #E3F2FD 0%, #0078D4 100%);
  --gradient-success: linear-gradient(135deg, #F1F8E9 0%, #107C10 100%);
  --gradient-warning: linear-gradient(135deg, #FFF8E1 0%, #FFB900 100%);
}
```

### 1.3 字体系统

#### 字体族
```css
:root {
  --font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", 
                 Roboto, "Helvetica Neue", Arial, sans-serif;
  --font-family-mono: "SF Mono", Monaco, "Cascadia Code", 
                      "Roboto Mono", Consolas, monospace;
}
```

#### 字体层级
```css
:root {
  /* 标题字体 */
  --font-size-h1: 24px;
  --font-weight-h1: 500;
  --line-height-h1: 1.2;
  
  --font-size-h2: 20px;
  --font-weight-h2: 500;
  --line-height-h2: 1.25;
  
  --font-size-h3: 16px;
  --font-weight-h3: 500;
  --line-height-h3: 1.3;
  
  /* 正文字体 */
  --font-size-body: 14px;
  --font-weight-body: 400;
  --line-height-body: 1.4;
  
  --font-size-caption: 12px;
  --font-weight-caption: 400;
  --line-height-caption: 1.3;
  
  /* 按钮字体 */
  --font-size-button: 14px;
  --font-weight-button: 500;
}
```

### 1.4 图标规范

#### 图标样式
- **风格:** Fluent Design线性图标风格
- **描边:** 2px统一描边宽度
- **圆角:** 2px圆角处理
- **尺寸规格:** 16px, 20px, 24px, 32px

#### 图标颜色
```css
.icon {
  color: var(--color-text-secondary);
  transition: color 0.15s ease;
}

.icon--primary { color: var(--color-primary); }
.icon--success { color: var(--color-success); }
.icon--warning { color: var(--color-warning); }
.icon--danger { color: var(--color-danger); }
```

### 1.5 间距和网格系统

#### 间距系统 (8px网格)
```css
:root {
  --spacing-xs: 4px;   /* 0.5x */
  --spacing-sm: 8px;   /* 1x */
  --spacing-md: 16px;  /* 2x */
  --spacing-lg: 24px;  /* 3x */
  --spacing-xl: 32px;  /* 4x */
  --spacing-xxl: 48px; /* 6x */
}
```

#### 圆角系统
```css
:root {
  --border-radius-sm: 4px;
  --border-radius-md: 8px;
  --border-radius-lg: 12px;
  --border-radius-xl: 16px;
}
```

#### 阴影系统
```css
:root {
  --shadow-sm: 0 1px 2px rgba(0, 0, 0, 0.05);
  --shadow-md: 0 4px 6px rgba(0, 0, 0, 0.07);
  --shadow-lg: 0 10px 15px rgba(0, 0, 0, 0.1);
  --shadow-xl: 0 20px 25px rgba(0, 0, 0, 0.15);
}
```

## 2. 组件设计规范

### 2.1 按钮组件

#### 主要按钮 (Primary)
```css
.btn-primary {
  background: var(--color-primary);
  color: var(--color-white);
  border: none;
  padding: 10px 20px;
  border-radius: var(--border-radius-md);
  font-size: var(--font-size-button);
  font-weight: var(--font-weight-button);
  cursor: pointer;
  transition: all 0.15s ease;
  min-height: 40px;
  display: inline-flex;
  align-items: center;
  gap: var(--spacing-sm);
}

.btn-primary:hover {
  background: var(--color-primary-hover);
  transform: translateY(-1px);
  box-shadow: var(--shadow-md);
}

.btn-primary:active {
  transform: translateY(0);
  box-shadow: var(--shadow-sm);
}
```

#### 次要按钮 (Secondary)
```css
.btn-secondary {
  background: var(--color-white);
  color: var(--color-primary);
  border: 1px solid var(--color-border);
  padding: 10px 20px;
  border-radius: var(--border-radius-md);
  font-size: var(--font-size-button);
  font-weight: var(--font-weight-button);
  cursor: pointer;
  transition: all 0.15s ease;
  min-height: 40px;
}

.btn-secondary:hover {
  border-color: var(--color-primary);
  color: var(--color-primary-hover);
  box-shadow: var(--shadow-sm);
}
```

#### 危险按钮 (Danger)
```css
.btn-danger {
  background: var(--color-danger);
  color: var(--color-white);
  border: none;
  padding: 10px 20px;
  border-radius: var(--border-radius-md);
  font-size: var(--font-size-button);
  font-weight: var(--font-weight-button);
  cursor: pointer;
  transition: all 0.15s ease;
  min-height: 40px;
}

.btn-danger:hover {
  background: #B71C1C;
  box-shadow: var(--shadow-md);
}
```

### 2.2 输入框组件

#### 标准输入框
```css
.input {
  background: var(--color-white);
  border: 1px solid var(--color-border);
  border-radius: var(--border-radius-md);
  padding: 10px 16px;
  font-size: var(--font-size-body);
  color: var(--color-text-primary);
  transition: all 0.15s ease;
  width: 100%;
  min-height: 40px;
}

.input:focus {
  outline: none;
  border-color: var(--color-primary);
  box-shadow: 0 0 0 3px var(--color-primary-light);
}

.input::placeholder {
  color: var(--color-text-tertiary);
}
```

#### 搜索输入框
```css
.search-input {
  position: relative;
}

.search-input input {
  padding-left: 40px;
}

.search-input::before {
  content: "";
  position: absolute;
  left: 12px;
  top: 50%;
  transform: translateY(-50%);
  width: 16px;
  height: 16px;
  background-image: url("data:image/svg+xml...");
}
```

### 2.3 卡片和面板组件

#### 基础卡片
```css
.card {
  background: var(--color-white);
  border-radius: var(--border-radius-lg);
  box-shadow: var(--shadow-sm);
  border: 1px solid var(--color-border-light);
  overflow: hidden;
  transition: all 0.2s ease;
}

.card:hover {
  box-shadow: var(--shadow-md);
  border-color: var(--color-border);
}

.card-header {
  padding: var(--spacing-lg);
  border-bottom: 1px solid var(--color-border-light);
}

.card-body {
  padding: var(--spacing-lg);
}

.card-title {
  font-size: var(--font-size-h3);
  font-weight: var(--font-weight-h3);
  color: var(--color-text-primary);
  margin: 0;
}
```

#### 状态面板
```css
.status-panel {
  background: var(--color-background);
  border: 1px solid var(--color-border);
  border-radius: var(--border-radius-md);
  padding: var(--spacing-md);
}

.status-panel--success {
  background: var(--color-success-light);
  border-color: var(--color-success);
}

.status-panel--warning {
  background: var(--color-warning-light);
  border-color: var(--color-warning);
}

.status-panel--danger {
  background: var(--color-danger-light);
  border-color: var(--color-danger);
}
```

### 2.4 进度条和状态组件

#### 线性进度条
```css
.progress {
  width: 100%;
  height: 8px;
  background: var(--color-background);
  border-radius: var(--border-radius-sm);
  overflow: hidden;
}

.progress-bar {
  height: 100%;
  background: var(--gradient-primary);
  border-radius: var(--border-radius-sm);
  transition: width 0.3s ease;
  position: relative;
}

.progress-bar::after {
  content: "";
  position: absolute;
  top: 0;
  left: 0;
  right: 0;
  bottom: 0;
  background: linear-gradient(
    90deg,
    transparent 0%,
    rgba(255, 255, 255, 0.3) 50%,
    transparent 100%
  );
  animation: shimmer 2s infinite;
}

@keyframes shimmer {
  0% { transform: translateX(-100%); }
  100% { transform: translateX(100%); }
}
```

#### 圆形进度环
```css
.progress-circle {
  position: relative;
  width: 80px;
  height: 80px;
  margin: var(--spacing-md) auto;
}

.progress-circle svg {
  width: 100%;
  height: 100%;
  transform: rotate(-90deg);
}

.progress-circle-bg {
  fill: none;
  stroke: var(--color-background);
  stroke-width: 6;
}

.progress-circle-fill {
  fill: none;
  stroke: var(--color-primary);
  stroke-width: 6;
  stroke-linecap: round;
  stroke-dasharray: 251.2;
  stroke-dashoffset: 251.2;
  animation: progress-fill 2s ease-out forwards;
}

@keyframes progress-fill {
  to {
    stroke-dashoffset: calc(251.2 * (1 - var(--progress, 0)));
  }
}
```

## 3. 界面设计规范

### 3.1 主界面布局

#### 整体布局结构
```css
.app-container {
  display: grid;
  grid-template-columns: 240px 1fr 300px;
  grid-template-rows: auto 1fr auto;
  height: 100vh;
  background: var(--color-background);
}

.app-header {
  grid-column: 1 / -1;
  height: 48px;
  background: var(--color-white);
  border-bottom: 1px solid var(--color-border);
  display: flex;
  align-items: center;
  padding: 0 var(--spacing-md);
}

.app-sidebar {
  grid-row: 2;
  background: var(--color-white);
  border-right: 1px solid var(--color-border);
  overflow-y: auto;
}

.app-main {
  grid-row: 2;
  padding: var(--spacing-lg);
  overflow: hidden;
  display: flex;
  flex-direction: column;
}

.app-aside {
  grid-row: 2;
  background: var(--color-white);
  border-left: 1px solid var(--color-border);
  padding: var(--spacing-lg);
  overflow-y: auto;
}

.app-footer {
  grid-column: 1 / -1;
  height: 32px;
  background: var(--color-surface);
  border-top: 1px solid var(--color-border);
  display: flex;
  align-items: center;
  padding: 0 var(--spacing-md);
  font-size: var(--font-size-caption);
  color: var(--color-text-secondary);
}
```

#### 响应式布局
```css
@media (max-width: 1200px) {
  .app-container {
    grid-template-columns: 200px 1fr 280px;
  }
}

@media (max-width: 1024px) {
  .app-container {
    grid-template-columns: 180px 1fr;
    grid-template-areas: 
      "header header"
      "sidebar main"
      "footer footer";
  }
  
  .app-aside {
    display: none;
  }
}

@media (max-width: 768px) {
  .app-container {
    grid-template-columns: 1fr;
    grid-template-areas:
      "header"
      "main" 
      "footer";
  }
  
  .app-sidebar {
    position: absolute;
    left: -240px;
    top: 48px;
    bottom: 32px;
    width: 240px;
    z-index: 1000;
    transition: left 0.3s ease;
  }
  
  .app-sidebar.is-open {
    left: 0;
  }
}
```

### 3.2 侧边栏设计

#### 导航菜单
```css
.nav-menu {
  list-style: none;
  margin: 0;
  padding: var(--spacing-md) 0;
}

.nav-item {
  margin-bottom: 2px;
}

.nav-link {
  display: flex;
  align-items: center;
  gap: var(--spacing-md);
  padding: 12px var(--spacing-lg);
  color: var(--color-text-secondary);
  text-decoration: none;
  border-radius: var(--border-radius-md);
  margin: 0 var(--spacing-md);
  transition: all 0.15s ease;
  font-size: var(--font-size-body);
}

.nav-link:hover {
  background: var(--color-background);
  color: var(--color-text-primary);
}

.nav-link.is-active {
  background: var(--color-primary-light);
  color: var(--color-primary);
}

.nav-link .nav-icon {
  width: 20px;
  height: 20px;
  flex-shrink: 0;
}

.nav-link .nav-badge {
  margin-left: auto;
  background: var(--color-primary);
  color: var(--color-white);
  font-size: 11px;
  padding: 2px 6px;
  border-radius: 10px;
  min-width: 20px;
  text-align: center;
}
```

#### 磁盘选择器
```css
.disk-selector {
  padding: var(--spacing-lg);
  border-bottom: 1px solid var(--color-border-light);
}

.disk-item {
  display: flex;
  align-items: center;
  gap: var(--spacing-md);
  padding: var(--spacing-md);
  border-radius: var(--border-radius-md);
  cursor: pointer;
  transition: all 0.15s ease;
}

.disk-item:hover {
  background: var(--color-background);
}

.disk-item.is-selected {
  background: var(--color-primary-light);
  color: var(--color-primary);
}

.disk-icon {
  width: 24px;
  height: 24px;
  flex-shrink: 0;
}

.disk-info {
  flex: 1;
  min-width: 0;
}

.disk-name {
  font-weight: 500;
  font-size: var(--font-size-body);
  margin-bottom: 2px;
}

.disk-usage {
  font-size: var(--font-size-caption);
  color: var(--color-text-tertiary);
}

.disk-progress {
  width: 100%;
  height: 4px;
  background: var(--color-background);
  border-radius: 2px;
  margin-top: 4px;
  overflow: hidden;
}

.disk-progress-bar {
  height: 100%;
  background: var(--color-primary);
  border-radius: 2px;
  transition: width 0.3s ease;
}
```

### 3.3 数据可视化图表设计

#### 饼图样式
```css
.pie-chart {
  position: relative;
  width: 300px;
  height: 300px;
  margin: 0 auto;
}

.pie-chart svg {
  width: 100%;
  height: 100%;
  transform: rotate(-90deg);
}

.pie-slice {
  fill: var(--slice-color);
  stroke: var(--color-white);
  stroke-width: 2;
  transition: all 0.2s ease;
  cursor: pointer;
}

.pie-slice:hover {
  filter: brightness(1.1);
  transform-origin: center;
  transform: scale(1.05);
}

.pie-legend {
  display: flex;
  flex-wrap: wrap;
  gap: var(--spacing-md);
  justify-content: center;
  margin-top: var(--spacing-lg);
}

.legend-item {
  display: flex;
  align-items: center;
  gap: var(--spacing-sm);
  font-size: var(--font-size-caption);
}

.legend-color {
  width: 12px;
  height: 12px;
  border-radius: 2px;
  flex-shrink: 0;
}
```

#### 树形图样式
```css
.tree-map {
  position: relative;
  width: 100%;
  height: 400px;
  border: 1px solid var(--color-border);
  border-radius: var(--border-radius-md);
  overflow: hidden;
}

.tree-node {
  position: absolute;
  border: 1px solid rgba(255, 255, 255, 0.5);
  cursor: pointer;
  transition: all 0.2s ease;
  display: flex;
  align-items: center;
  justify-content: center;
  font-size: var(--font-size-caption);
  color: var(--color-white);
  text-align: center;
  padding: 4px;
  box-sizing: border-box;
}

.tree-node:hover {
  border-color: var(--color-white);
  border-width: 2px;
  z-index: 1;
}

.tree-node--large {
  font-size: var(--font-size-body);
  font-weight: 500;
}

.tree-node--small {
  font-size: 10px;
}
```

### 3.4 对话框和模态框设计

#### 基础模态框
```css
.modal-overlay {
  position: fixed;
  top: 0;
  left: 0;
  right: 0;
  bottom: 0;
  background: rgba(0, 0, 0, 0.5);
  display: flex;
  align-items: center;
  justify-content: center;
  z-index: 1000;
  opacity: 0;
  visibility: hidden;
  transition: all 0.2s ease;
}

.modal-overlay.is-open {
  opacity: 1;
  visibility: visible;
}

.modal {
  background: var(--color-white);
  border-radius: var(--border-radius-xl);
  box-shadow: var(--shadow-xl);
  max-width: 500px;
  width: 90vw;
  max-height: 80vh;
  overflow: hidden;
  transform: scale(0.9);
  transition: transform 0.2s ease;
}

.modal-overlay.is-open .modal {
  transform: scale(1);
}

.modal-header {
  padding: var(--spacing-lg) var(--spacing-xl);
  border-bottom: 1px solid var(--color-border-light);
  display: flex;
  align-items: center;
  gap: var(--spacing-md);
}

.modal-title {
  font-size: var(--font-size-h3);
  font-weight: var(--font-weight-h3);
  margin: 0;
  flex: 1;
}

.modal-close {
  background: none;
  border: none;
  padding: 4px;
  cursor: pointer;
  border-radius: var(--border-radius-sm);
  color: var(--color-text-secondary);
  transition: all 0.15s ease;
}

.modal-close:hover {
  background: var(--color-background);
  color: var(--color-text-primary);
}

.modal-body {
  padding: var(--spacing-xl);
}

.modal-footer {
  padding: var(--spacing-lg) var(--spacing-xl);
  border-top: 1px solid var(--color-border-light);
  display: flex;
  gap: var(--spacing-md);
  justify-content: flex-end;
}
```

#### 确认删除对话框
```css
.delete-modal .modal-header {
  background: var(--color-danger-light);
  color: var(--color-danger);
}

.delete-modal .modal-icon {
  width: 24px;
  height: 24px;
  color: var(--color-danger);
}

.file-list {
  max-height: 200px;
  overflow-y: auto;
  border: 1px solid var(--color-border-light);
  border-radius: var(--border-radius-md);
  margin: var(--spacing-md) 0;
}

.file-item {
  display: flex;
  align-items: center;
  gap: var(--spacing-md);
  padding: var(--spacing-md);
  border-bottom: 1px solid var(--color-border-light);
}

.file-item:last-child {
  border-bottom: none;
}

.file-icon {
  width: 16px;
  height: 16px;
  flex-shrink: 0;
}

.file-name {
  flex: 1;
  font-size: var(--font-size-body);
  color: var(--color-text-primary);
}

.file-size {
  font-size: var(--font-size-caption);
  color: var(--color-text-secondary);
}

.risk-level {
  padding: 2px 8px;
  border-radius: var(--border-radius-sm);
  font-size: var(--font-size-caption);
  font-weight: 500;
}

.risk-level--low {
  background: var(--color-success-light);
  color: var(--color-success);
}

.risk-level--medium {
  background: var(--color-warning-light);
  color: var(--color-warning);
}

.risk-level--high {
  background: var(--color-danger-light);
  color: var(--color-danger);
}
```

## 4. 交互动画规范

### 4.1 动画时长系统

```css
:root {
  --duration-instant: 0.05s;
  --duration-fast: 0.15s;
  --duration-normal: 0.2s;
  --duration-slow: 0.3s;
  --duration-slower: 0.5s;
}
```

### 4.2 缓动函数

```css
:root {
  --ease-out: cubic-bezier(0.25, 0.46, 0.45, 0.94);
  --ease-in: cubic-bezier(0.55, 0.055, 0.675, 0.19);
  --ease-in-out: cubic-bezier(0.645, 0.045, 0.355, 1);
  --ease-back: cubic-bezier(0.68, -0.55, 0.265, 1.55);
}
```

### 4.3 页面切换动画

#### 淡入淡出切换
```css
.page-transition-enter {
  opacity: 0;
}

.page-transition-enter-active {
  opacity: 1;
  transition: opacity var(--duration-normal) var(--ease-out);
}

.page-transition-exit {
  opacity: 1;
}

.page-transition-exit-active {
  opacity: 0;
  transition: opacity var(--duration-fast) var(--ease-in);
}
```

#### 滑动切换
```css
.slide-transition-enter {
  transform: translateX(100%);
}

.slide-transition-enter-active {
  transform: translateX(0);
  transition: transform var(--duration-normal) var(--ease-out);
}

.slide-transition-exit {
  transform: translateX(0);
}

.slide-transition-exit-active {
  transform: translateX(-100%);
  transition: transform var(--duration-normal) var(--ease-in);
}
```

### 4.4 扫描进度动画

```css
.scanning-animation {
  position: relative;
  overflow: hidden;
}

.scanning-animation::after {
  content: "";
  position: absolute;
  top: 0;
  left: -100%;
  width: 100%;
  height: 100%;
  background: linear-gradient(
    90deg,
    transparent 0%,
    rgba(0, 120, 212, 0.3) 50%,
    transparent 100%
  );
  animation: scan-sweep 2s infinite;
}

@keyframes scan-sweep {
  0% { left: -100%; }
  100% { left: 100%; }
}

.pulse-animation {
  animation: pulse 2s infinite;
}

@keyframes pulse {
  0%, 100% { opacity: 1; }
  50% { opacity: 0.6; }
}
```

### 4.5 用户反馈动画

#### 成功提示动画
```css
.success-animation {
  animation: success-pop 0.5s var(--ease-back);
}

@keyframes success-pop {
  0% { 
    transform: scale(0.8);
    opacity: 0;
  }
  50% { 
    transform: scale(1.1);
  }
  100% { 
    transform: scale(1);
    opacity: 1;
  }
}
```

#### 错误摇摆动画
```css
.error-animation {
  animation: error-shake 0.5s var(--ease-in-out);
}

@keyframes error-shake {
  0%, 100% { transform: translateX(0); }
  10%, 30%, 50%, 70%, 90% { transform: translateX(-4px); }
  20%, 40%, 60%, 80% { transform: translateX(4px); }
}
```

## 5. 状态设计规范

### 5.1 加载状态

#### 骨架屏
```css
.skeleton {
  background: linear-gradient(
    90deg,
    var(--color-background) 0%,
    var(--color-border) 50%,
    var(--color-background) 100%
  );
  background-size: 200% 100%;
  animation: skeleton-loading 1.5s infinite;
  border-radius: var(--border-radius-sm);
}

@keyframes skeleton-loading {
  0% { background-position: 200% 0; }
  100% { background-position: -200% 0; }
}

.skeleton-text {
  height: 16px;
  margin-bottom: var(--spacing-sm);
}

.skeleton-text:last-child {
  width: 60%;
}

.skeleton-circle {
  width: 40px;
  height: 40px;
  border-radius: 50%;
}
```

#### 加载指示器
```css
.loading-spinner {
  width: 32px;
  height: 32px;
  border: 3px solid var(--color-border);
  border-top-color: var(--color-primary);
  border-radius: 50%;
  animation: spin 1s linear infinite;
}

@keyframes spin {
  to { transform: rotate(360deg); }
}
```

### 5.2 空状态设计

```css
.empty-state {
  text-align: center;
  padding: var(--spacing-xxl) var(--spacing-lg);
  color: var(--color-text-secondary);
}

.empty-state-icon {
  width: 64px;
  height: 64px;
  margin: 0 auto var(--spacing-lg);
  opacity: 0.5;
}

.empty-state-title {
  font-size: var(--font-size-h3);
  font-weight: var(--font-weight-h3);
  color: var(--color-text-primary);
  margin-bottom: var(--spacing-sm);
}

.empty-state-description {
  font-size: var(--font-size-body);
  line-height: var(--line-height-body);
  max-width: 300px;
  margin: 0 auto;
}
```

### 5.3 错误状态设计

```css
.error-state {
  text-align: center;
  padding: var(--spacing-lg);
  background: var(--color-danger-light);
  border: 1px solid var(--color-danger);
  border-radius: var(--border-radius-md);
  color: var(--color-danger);
}

.error-icon {
  width: 24px;
  height: 24px;
  margin-bottom: var(--spacing-md);
}

.error-title {
  font-weight: var(--font-weight-h3);
  margin-bottom: var(--spacing-sm);
}

.error-message {
  font-size: var(--font-size-body);
  margin-bottom: var(--spacing-md);
}

.error-actions {
  display: flex;
  gap: var(--spacing-sm);
  justify-content: center;
}
```

### 5.4 成功状态设计

```css
.success-state {
  background: var(--color-success-light);
  border: 1px solid var(--color-success);
  border-radius: var(--border-radius-md);
  padding: var(--spacing-md);
  color: var(--color-success);
  display: flex;
  align-items: flex-start;
  gap: var(--spacing-md);
}

.success-icon {
  width: 20px;
  height: 20px;
  flex-shrink: 0;
  margin-top: 2px;
}

.success-content {
  flex: 1;
}

.success-title {
  font-weight: 500;
  margin-bottom: 4px;
}

.success-message {
  font-size: var(--font-size-caption);
  color: #0D5016;
}
```

## 6. 可访问性规范

### 6.1 颜色对比度要求

所有文本和背景的对比度必须满足WCAG 2.1 AA标准：
- 普通文本：对比度 ≥ 4.5:1
- 大文本(18px+或14px粗体)：对比度 ≥ 3:1
- 图形和UI组件：对比度 ≥ 3:1

### 6.2 字体大小要求

```css
/* 最小字体大小 */
:root {
  --font-size-minimum: 12px;
}

/* 支持用户自定义字体大小 */
html {
  font-size: 100%; /* 16px base size */
}

/* 响应用户系统偏好 */
@media (prefers-reduced-motion: reduce) {
  *, *::before, *::after {
    animation-duration: 0.01ms !important;
    animation-iteration-count: 1 !important;
    transition-duration: 0.01ms !important;
  }
}
```

### 6.3 键盘导航支持

```css
/* 焦点指示器 */
.focus-visible {
  outline: 2px solid var(--color-primary);
  outline-offset: 2px;
  border-radius: var(--border-radius-sm);
}

/* 跳过链接 */
.skip-link {
  position: absolute;
  left: -9999px;
  z-index: 999;
  padding: var(--spacing-sm) var(--spacing-md);
  background: var(--color-primary);
  color: var(--color-white);
  text-decoration: none;
  border-radius: var(--border-radius-md);
}

.skip-link:focus {
  left: var(--spacing-md);
  top: var(--spacing-md);
}

/* 键盘导航状态 */
[tabindex="-1"]:focus {
  outline: none;
}

button:focus-visible,
input:focus-visible,
select:focus-visible,
textarea:focus-visible {
  outline: 2px solid var(--color-primary);
  outline-offset: 2px;
}
```

### 6.4 屏幕阅读器支持

```css
/* 屏幕阅读器专用文本 */
.sr-only {
  position: absolute;
  width: 1px;
  height: 1px;
  padding: 0;
  margin: -1px;
  overflow: hidden;
  clip: rect(0, 0, 0, 0);
  white-space: nowrap;
  border: 0;
}

/* 视觉隐藏但对屏幕阅读器可见 */
.visually-hidden {
  position: absolute !important;
  height: 1px;
  width: 1px;
  overflow: hidden;
  clip: rect(1px, 1px, 1px, 1px);
}
```

## 7. 开发实现指南

### 7.1 CSS变量定义

```css
:root {
  /* 主题切换支持 */
  --theme: 'light';
  
  /* 基础颜色 */
  --color-white: #FFFFFF;
  --color-black: #000000;
  --color-transparent: transparent;
  
  /* 功能颜色 */
  --color-primary: #0078D4;
  --color-primary-hover: #106EBE;
  --color-primary-light: #E3F2FD;
  --color-primary-dark: #005A9E;
  
  /* 中性色 */
  --color-gray-50: #F8F9FA;
  --color-gray-100: #F1F3F4;
  --color-gray-200: #E9ECEF;
  --color-gray-300: #DEE2E6;
  --color-gray-400: #CED4DA;
  --color-gray-500: #ADB5BD;
  --color-gray-600: #6C757D;
  --color-gray-700: #495057;
  --color-gray-800: #343A40;
  --color-gray-900: #212529;
  
  /* 语义颜色 */
  --color-success: #107C10;
  --color-success-light: #F1F8E9;
  --color-warning: #FFB900;
  --color-warning-light: #FFF8E1;
  --color-danger: #D13438;
  --color-danger-light: #FFEBEE;
  --color-info: #0078D4;
  --color-info-light: #E3F2FD;
  
  /* 阴影 */
  --shadow-xs: 0 1px 2px rgba(0, 0, 0, 0.05);
  --shadow-sm: 0 1px 3px rgba(0, 0, 0, 0.1), 0 1px 2px rgba(0, 0, 0, 0.06);
  --shadow-md: 0 4px 6px rgba(0, 0, 0, 0.07), 0 2px 4px rgba(0, 0, 0, 0.06);
  --shadow-lg: 0 10px 15px rgba(0, 0, 0, 0.1), 0 4px 6px rgba(0, 0, 0, 0.05);
  --shadow-xl: 0 20px 25px rgba(0, 0, 0, 0.1), 0 10px 10px rgba(0, 0, 0, 0.04);
  
  /* Z-index层级 */
  --z-dropdown: 1000;
  --z-sticky: 1020;
  --z-fixed: 1030;
  --z-modal-backdrop: 1040;
  --z-modal: 1050;
  --z-popover: 1060;
  --z-tooltip: 1070;
}
```

### 7.2 响应式断点

```css
:root {
  --breakpoint-xs: 0;
  --breakpoint-sm: 576px;
  --breakpoint-md: 768px;
  --breakpoint-lg: 992px;
  --breakpoint-xl: 1200px;
  --breakpoint-xxl: 1400px;
}

/* 媒体查询混合宏 */
@custom-media --xs-up (min-width: 0);
@custom-media --sm-up (min-width: 576px);
@custom-media --md-up (min-width: 768px);
@custom-media --lg-up (min-width: 992px);
@custom-media --xl-up (min-width: 1200px);
@custom-media --xxl-up (min-width: 1400px);

@custom-media --xs-down (max-width: 575.98px);
@custom-media --sm-down (max-width: 767.98px);
@custom-media --md-down (max-width: 991.98px);
@custom-media --lg-down (max-width: 1199.98px);
@custom-media --xl-down (max-width: 1399.98px);
```

### 7.3 工具类

```css
/* 间距工具类 */
.m-0 { margin: 0; }
.m-1 { margin: var(--spacing-xs); }
.m-2 { margin: var(--spacing-sm); }
.m-3 { margin: var(--spacing-md); }
.m-4 { margin: var(--spacing-lg); }
.m-5 { margin: var(--spacing-xl); }
.m-6 { margin: var(--spacing-xxl); }

.p-0 { padding: 0; }
.p-1 { padding: var(--spacing-xs); }
.p-2 { padding: var(--spacing-sm); }
.p-3 { padding: var(--spacing-md); }
.p-4 { padding: var(--spacing-lg); }
.p-5 { padding: var(--spacing-xl); }
.p-6 { padding: var(--spacing-xxl); }

/* 文本工具类 */
.text-left { text-align: left; }
.text-center { text-align: center; }
.text-right { text-align: right; }

.text-primary { color: var(--color-primary); }
.text-secondary { color: var(--color-text-secondary); }
.text-success { color: var(--color-success); }
.text-warning { color: var(--color-warning); }
.text-danger { color: var(--color-danger); }

.fw-normal { font-weight: 400; }
.fw-medium { font-weight: 500; }
.fw-bold { font-weight: 700; }

/* 显示工具类 */
.d-none { display: none; }
.d-block { display: block; }
.d-flex { display: flex; }
.d-grid { display: grid; }

/* Flexbox工具类 */
.flex-row { flex-direction: row; }
.flex-column { flex-direction: column; }
.justify-start { justify-content: flex-start; }
.justify-center { justify-content: center; }
.justify-end { justify-content: flex-end; }
.justify-between { justify-content: space-between; }
.align-start { align-items: flex-start; }
.align-center { align-items: center; }
.align-end { align-items: flex-end; }

/* 圆角工具类 */
.rounded-none { border-radius: 0; }
.rounded-sm { border-radius: var(--border-radius-sm); }
.rounded { border-radius: var(--border-radius-md); }
.rounded-lg { border-radius: var(--border-radius-lg); }
.rounded-xl { border-radius: var(--border-radius-xl); }
.rounded-full { border-radius: 50%; }
```

### 7.4 动画实现

```css
/* 通用过渡类 */
.transition {
  transition: all var(--duration-normal) var(--ease-out);
}

.transition-colors {
  transition: color var(--duration-normal) var(--ease-out),
              background-color var(--duration-normal) var(--ease-out),
              border-color var(--duration-normal) var(--ease-out);
}

.transition-transform {
  transition: transform var(--duration-normal) var(--ease-out);
}

/* 动画实用类 */
.animate-spin {
  animation: spin 1s linear infinite;
}

.animate-pulse {
  animation: pulse 2s cubic-bezier(0.4, 0, 0.6, 1) infinite;
}

.animate-bounce {
  animation: bounce 1s infinite;
}

/* 动画关键帧 */
@keyframes spin {
  to { transform: rotate(360deg); }
}

@keyframes pulse {
  0%, 100% { opacity: 1; }
  50% { opacity: 0.5; }
}

@keyframes bounce {
  0%, 100% {
    transform: translateY(-25%);
    animation-timing-function: cubic-bezier(0.8, 0, 1, 1);
  }
  50% {
    transform: none;
    animation-timing-function: cubic-bezier(0, 0, 0.2, 1);
  }
}
```

## 8. 设计规范总结

### 8.1 核心设计原则

1. **内容优先** - 突出核心功能，减少视觉干扰
2. **一致性** - 统一的视觉语言和交互模式  
3. **可访问性** - 考虑不同用户群体的使用需求
4. **性能优化** - 高效的CSS和动画实现
5. **响应式** - 适配不同屏幕尺寸和缩放比例

### 8.2 设计检查清单

**视觉设计：**
- [ ] 使用统一的色彩系统
- [ ] 保持一致的字体层级
- [ ] 合理的间距和布局比例
- [ ] 清晰的视觉层次

**交互设计：**
- [ ] 明确的操作反馈
- [ ] 平滑的过渡动画
- [ ] 直观的导航结构
- [ ] 友好的错误处理

**可访问性：**
- [ ] 充足的颜色对比度
- [ ] 键盘导航支持
- [ ] 屏幕阅读器兼容
- [ ] 响应式设计适配

**开发实现：**
- [ ] 语义化的HTML结构
- [ ] 模块化的CSS组织
- [ ] 高性能的动画实现
- [ ] 浏览器兼容性测试

---

*本设计规范文档为产品界面设计的标准指南，确保设计一致性和开发效率。随着产品迭代可能会有优化和更新。*