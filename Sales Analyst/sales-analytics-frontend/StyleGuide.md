# 🎨 Sales Analytics Platform - Style Guide & Design System

## Table of Contents
1. [Design Philosophy](#design-philosophy)
2. [Color Palette](#color-palette)
3. [Typography](#typography)
4. [Component Design System](#component-design-system)
5. [Data Visualization Guidelines](#data-visualization-guidelines)
6. [Layout & Spacing](#layout--spacing)
7. [Accessibility Standards](#accessibility-standards)
8. [Platform-Specific Patterns](#platform-specific-patterns)
9. [Implementation Guidelines](#implementation-guidelines)

---

## Design Philosophy

### Core Principles
- **Data-First Design**: Every design decision prioritizes data clarity and actionability
- **Professional Trust**: Instill confidence in business-critical decisions
- **Cognitive Load Reduction**: Minimize mental effort required to interpret information
- **Scalable Consistency**: Maintain design coherence across complex feature sets
- **Accessible by Default**: WCAG 2.1 AA compliance for all users

### Visual Characteristics
- **Clean & Modern**: Minimal design with purposeful whitespace
- **Information Hierarchy**: Clear visual structure for complex data
- **Contextual Color**: Meaningful color usage for data insights
- **Progressive Disclosure**: Show relevant information at the right time

---

## Color Palette

### Core Brand Colors

#### Primary Palette
```css
/* Primary Blue - Trust, Technology, Professionalism */
--primary-50: hsl(214, 100%, 97%)    /* #f0f7ff */
--primary-100: hsl(214, 95%, 93%)    /* #dbeafe */
--primary-200: hsl(214, 87%, 85%)    /* #bfdbfe */
--primary-300: hsl(214, 84%, 74%)    /* #93c5fd */
--primary-400: hsl(214, 89%, 64%)    /* #60a5fa */
--primary-500: hsl(214, 93%, 54%)    /* #3b82f6 */
--primary-600: hsl(221, 83%, 53%)    /* #2563eb */
--primary-700: hsl(224, 76%, 48%)    /* #1d4ed8 */
--primary-800: hsl(226, 71%, 40%)    /* #1e40af */
--primary-900: hsl(224, 64%, 33%)    /* #1e3a8a */
--primary-950: hsl(226, 56%, 20%)    /* #172554 */
```

#### Neutral Palette
```css
/* Sophisticated Grays - Background, Text, Borders */
--neutral-50: hsl(210, 40%, 98%)     /* #f8fafc */
--neutral-100: hsl(210, 40%, 96%)    /* #f1f5f9 */
--neutral-200: hsl(214, 32%, 91%)    /* #e2e8f0 */
--neutral-300: hsl(213, 27%, 84%)    /* #cbd5e1 */
--neutral-400: hsl(215, 20%, 65%)    /* #94a3b8 */
--neutral-500: hsl(215, 16%, 47%)    /* #64748b */
--neutral-600: hsl(215, 19%, 35%)    /* #475569 */
--neutral-700: hsl(215, 25%, 27%)    /* #334155 */
--neutral-800: hsl(217, 33%, 17%)    /* #1e293b */
--neutral-900: hsl(222, 47%, 11%)    /* #0f172a */
--neutral-950: hsl(229, 84%, 5%)     /* #020617 */
```

### Semantic Colors

#### Success (Growth, Profit, Positive Metrics)
```css
--success-50: hsl(138, 76%, 97%)     /* #f0fdf4 */
--success-100: hsl(141, 84%, 93%)    /* #dcfce7 */
--success-200: hsl(141, 79%, 85%)    /* #bbf7d0 */
--success-300: hsl(142, 77%, 73%)    /* #86efac */
--success-400: hsl(142, 69%, 58%)    /* #4ade80 */
--success-500: hsl(142, 71%, 45%)    /* #22c55e */
--success-600: hsl(142, 76%, 36%)    /* #16a34a */
--success-700: hsl(142, 72%, 29%)    /* #15803d */
--success-800: hsl(143, 64%, 24%)    /* #166534 */
--success-900: hsl(144, 61%, 20%)    /* #14532d */
```

#### Warning (Attention, Moderate Risk)
```css
--warning-50: hsl(48, 100%, 96%)     /* #fffbeb */
--warning-100: hsl(48, 96%, 89%)     /* #fef3c7 */
--warning-200: hsl(48, 97%, 77%)     /* #fed7aa */
--warning-300: hsl(46, 97%, 65%)     /* #fdba74 */
--warning-400: hsl(43, 96%, 56%)     /* #fb923c */
--warning-500: hsl(38, 92%, 50%)     /* #f97316 */
--warning-600: hsl(32, 95%, 44%)     /* #ea580c */
--warning-700: hsl(26, 90%, 37%)     /* #c2410c */
--warning-800: hsl(23, 83%, 31%)     /* #9a3412 */
--warning-900: hsl(21, 80%, 26%)     /* #7c2d12 */
```

#### Error (Loss, Critical Issues)
```css
--error-50: hsl(0, 86%, 97%)         /* #fef2f2 */
--error-100: hsl(0, 93%, 94%)        /* #fee2e2 */
--error-200: hsl(0, 96%, 89%)        /* #fecaca */
--error-300: hsl(0, 94%, 82%)        /* #fca5a5 */
--error-400: hsl(0, 91%, 71%)        /* #f87171 */
--error-500: hsl(0, 84%, 60%)        /* #ef4444 */
--error-600: hsl(0, 72%, 51%)        /* #dc2626 */
--error-700: hsl(0, 74%, 42%)        /* #b91c1c */
--error-800: hsl(0, 70%, 35%)        /* #991b1b */
--error-900: hsl(0, 63%, 31%)        /* #7f1d1d */
```

#### Information (Insights, Neutral Updates)
```css
--info-50: hsl(204, 100%, 97%)       /* #eff6ff */
--info-100: hsl(204, 94%, 94%)       /* #dbeafe */
--info-200: hsl(201, 94%, 86%)       /* #bfdbfe */
--info-300: hsl(199, 95%, 74%)       /* #93c5fd */
--info-400: hsl(198, 93%, 60%)       /* #60a5fa */
--info-500: hsl(198, 89%, 48%)       /* #3b82f6 */
--info-600: hsl(200, 98%, 39%)       /* #2563eb */
--info-700: hsl(201, 90%, 27%)       /* #1d4ed8 */
--info-800: hsl(201, 83%, 21%)       /* #1e40af */
--info-900: hsl(202, 80%, 24%)       /* #1e3a8a */
```

### Data Visualization Colors

#### Primary Chart Colors (Colorblind-Friendly)
```css
/* Optimized for accessibility and data distinction */
--viz-blue: hsl(221, 83%, 53%)       /* #2563eb - Primary data */
--viz-emerald: hsl(158, 64%, 52%)    /* #10b981 - Growth/Positive */
--viz-amber: hsl(43, 96%, 56%)       /* #f59e0b - Warning/Attention */
--viz-rose: hsl(351, 83%, 61%)       /* #f43f5e - Negative/Loss */
--viz-violet: hsl(262, 83%, 58%)     /* #8b5cf6 - Secondary data */
--viz-cyan: hsl(188, 94%, 42%)       /* #0891b2 - Tertiary data */
--viz-orange: hsl(25, 95%, 53%)      /* #f97316 - Accent */
--viz-pink: hsl(328, 85%, 70%)       /* #ec4899 - Special categories */
```

#### Chart Background & Grid
```css
--chart-background: hsl(210, 40%, 98%)
--chart-grid: hsl(214, 32%, 91%)
--chart-axis: hsl(215, 20%, 65%)
--chart-text: hsl(215, 25%, 27%)
```

### Platform Integration Colors

#### Platform Brand Colors
```css
/* E-commerce Platforms */
--amazon: #ff9900
--amazon-dark: #e68a00
--ebay: #e53238
--ebay-dark: #cc1f24
--shopify: #96bf48
--shopify-dark: #7ba83a

/* Marketing Platforms */
--google-ads: #4285f4
--google-ads-dark: #2c5aa0
--facebook-ads: #1877f2
--facebook-ads-dark: #166fe5
--microsoft-ads: #00bcf2
--microsoft-ads-dark: #0099cc

/* Analytics Platforms */
--google-analytics: #e37400
--google-analytics-dark: #bf5f00
--google-trends: #4285f4
--google-trends-dark: #2c5aa0
```

---

## Typography

### Font Stack
```css
/* Primary Font - Inter (Clean, Modern, Data-Friendly) */
--font-primary: 'Inter', -apple-system, BlinkMacSystemFont, 'Segoe UI', 'Roboto', sans-serif;

/* Monospace Font - JetBrains Mono (Code, Data, Numbers) */
--font-mono: 'JetBrains Mono', 'SF Mono', Monaco, 'Cascadia Code', 'Roboto Mono', monospace;

/* Display Font - Cal Sans (Headlines, Branding) */
--font-display: 'Cal Sans', 'Inter', sans-serif;
```

### Type Scale
```css
/* Fluid Typography Scale */
--text-xs: clamp(0.75rem, 0.75rem + 0vw, 0.75rem);      /* 12px */
--text-sm: clamp(0.875rem, 0.875rem + 0vw, 0.875rem);   /* 14px */
--text-base: clamp(1rem, 1rem + 0vw, 1rem);             /* 16px */
--text-lg: clamp(1.125rem, 1.125rem + 0.2vw, 1.25rem);  /* 18-20px */
--text-xl: clamp(1.25rem, 1.25rem + 0.3vw, 1.5rem);     /* 20-24px */
--text-2xl: clamp(1.5rem, 1.5rem + 0.5vw, 2rem);        /* 24-32px */
--text-3xl: clamp(1.875rem, 1.875rem + 0.75vw, 2.5rem); /* 30-40px */
--text-4xl: clamp(2.25rem, 2.25rem + 1vw, 3rem);        /* 36-48px */
--text-5xl: clamp(3rem, 3rem + 1.5vw, 4rem);            /* 48-64px */
```

### Font Weights
```css
--font-thin: 100;
--font-light: 300;
--font-normal: 400;
--font-medium: 500;
--font-semibold: 600;
--font-bold: 700;
--font-extrabold: 800;
--font-black: 900;
```

### Line Heights
```css
--leading-none: 1;
--leading-tight: 1.25;
--leading-snug: 1.375;
--leading-normal: 1.5;
--leading-relaxed: 1.625;
--leading-loose: 2;
```

---

## Component Design System

### Button System
```tsx
// Primary Actions (CTAs, Important Actions)
<Button variant="primary" size="lg">
  Generate Report
</Button>

// Secondary Actions (Supporting Actions)
<Button variant="outline" size="md">
  Export Data
</Button>

// Destructive Actions (Delete, Remove)
<Button variant="destructive" size="md">
  Delete Dashboard
</Button>

// Ghost Actions (Subtle Interactions)
<Button variant="ghost" size="sm">
  Edit Settings
</Button>
```

### Card System
```tsx
// Dashboard Widgets
<Card variant="elevated" padding="lg">
  <CardHeader>
    <CardTitle>Revenue Overview</CardTitle>
    <CardDescription>Last 30 days performance</CardDescription>
  </CardHeader>
  <CardContent>
    {/* Chart or metrics content */}
  </CardContent>
</Card>

// Data Tables
<Card variant="outline" padding="none">
  <Table>
    {/* Table content */}
  </Table>
</Card>
```

### Badge System
```tsx
// Status Indicators
<Badge variant="success">Profitable</Badge>
<Badge variant="warning">Declining</Badge>
<Badge variant="error">Loss</Badge>
<Badge variant="info">New</Badge>

// Platform Badges
<Badge variant="platform" platform="amazon">Amazon</Badge>
<Badge variant="platform" platform="ebay">eBay</Badge>
```

---

## Data Visualization Guidelines

### Chart Color Usage

#### Single Series Charts
- Use `--viz-blue` for primary data
- Use semantic colors for performance indicators
- Maintain 4.5:1 contrast ratio with background

#### Multi-Series Charts
```css
/* Recommended order for multiple data series */
1. --viz-blue     (Primary)
2. --viz-emerald  (Secondary) 
3. --viz-amber    (Tertiary)
4. --viz-violet   (Quaternary)
5. --viz-cyan     (Quinary)
6. --viz-rose     (Senary)
```

#### Performance Indicators
- **Positive Growth**: Success colors (green spectrum)
- **Decline/Loss**: Error colors (red spectrum)  
- **Neutral/Stable**: Neutral colors (gray spectrum)
- **Attention Required**: Warning colors (amber spectrum)

### Chart Typography
```css
/* Chart Labels */
.chart-title { 
  font-size: var(--text-lg); 
  font-weight: var(--font-semibold);
  color: var(--neutral-900);
}

.chart-subtitle { 
  font-size: var(--text-sm); 
  font-weight: var(--font-normal);
  color: var(--neutral-600);
}

.chart-axis-label { 
  font-size: var(--text-xs); 
  font-weight: var(--font-medium);
  color: var(--neutral-700);
}

.chart-data-label { 
  font-family: var(--font-mono);
  font-size: var(--text-xs); 
  font-weight: var(--font-medium);
}
```

---

## Layout & Spacing

### Spacing Scale
```css
/* Consistent 8px base spacing system */
--space-px: 1px;
--space-0: 0;
--space-1: 0.25rem;   /* 4px */
--space-2: 0.5rem;    /* 8px */
--space-3: 0.75rem;   /* 12px */
--space-4: 1rem;      /* 16px */
--space-5: 1.25rem;   /* 20px */
--space-6: 1.5rem;    /* 24px */
--space-8: 2rem;      /* 32px */
--space-10: 2.5rem;   /* 40px */
--space-12: 3rem;     /* 48px */
--space-16: 4rem;     /* 64px */
--space-20: 5rem;     /* 80px */
--space-24: 6rem;     /* 96px */
```

### Grid System
```css
/* Dashboard Grid Layout */
.dashboard-grid {
  display: grid;
  grid-template-columns: repeat(12, 1fr);
  gap: var(--space-6);
  padding: var(--space-6);
}

/* Widget Sizing */
.widget-small { grid-column: span 3; }    /* 25% width */
.widget-medium { grid-column: span 6; }   /* 50% width */
.widget-large { grid-column: span 9; }    /* 75% width */
.widget-full { grid-column: span 12; }    /* 100% width */
```

### Container Sizes
```css
--container-sm: 640px;
--container-md: 768px; 
--container-lg: 1024px;
--container-xl: 1280px;
--container-2xl: 1536px;
--container-full: 100%;
```

---

## Accessibility Standards

### Color Contrast Requirements
- **Normal Text**: 4.5:1 minimum contrast ratio
- **Large Text**: 3:1 minimum contrast ratio  
- **UI Components**: 3:1 minimum contrast ratio
- **Focus Indicators**: 3:1 minimum contrast ratio

### Focus Management
```css
/* Focus Ring System */
.focus-ring {
  outline: 2px solid var(--primary-500);
  outline-offset: 2px;
  border-radius: 4px;
}

/* Skip Links */
.skip-link {
  position: absolute;
  left: -9999px;
  z-index: 999999;
  padding: 8px 16px;
  background: var(--primary-600);
  color: white;
  text-decoration: none;
}

.skip-link:focus {
  left: 6px;
  top: 6px;
}
```

### Screen Reader Support
- All interactive elements have accessible names
- Complex data tables include headers and captions
- Chart data available in alternative formats
- Loading states announced to screen readers

---

## Platform-Specific Patterns

### Amazon Integration UI
```css
.amazon-card {
  border-left: 4px solid var(--amazon);
  background: linear-gradient(135deg, 
    hsl(36, 100%, 99%) 0%, 
    hsl(36, 100%, 97%) 100%);
}

.amazon-badge {
  background: var(--amazon);
  color: white;
}
```

### eBay Integration UI  
```css
.ebay-card {
  border-left: 4px solid var(--ebay);
  background: linear-gradient(135deg, 
    hsl(357, 100%, 99%) 0%, 
    hsl(357, 100%, 97%) 100%);
}
```

### Google Ads Integration UI
```css
.google-card {
  border-left: 4px solid var(--google-ads);
  background: linear-gradient(135deg, 
    hsl(217, 100%, 99%) 0%, 
    hsl(217, 100%, 97%) 100%);
}
```

---

## Implementation Guidelines

### CSS Custom Properties Setup
```css
/* Update globals.css with enhanced color system */
:root {
  /* Primary Colors */
  --primary-50: 214 100% 97%;
  --primary-500: 214 93% 54%;
  --primary-900: 224 64% 33%;
  
  /* Semantic Colors */
  --success-500: 142 71% 45%;
  --warning-500: 38 92% 50%;
  --error-500: 0 84% 60%;
  --info-500: 198 89% 48%;
  
  /* Data Visualization */
  --viz-blue: 221 83% 53%;
  --viz-emerald: 158 64% 52%;
  --viz-amber: 43 96% 56%;
  --viz-rose: 351 83% 61%;
}
```

### Tailwind Configuration
```typescript
// Update tailwind.config.ts
module.exports = {
  theme: {
    extend: {
      colors: {
        // Enhanced color system
        primary: {
          50: 'hsl(var(--primary-50))',
          500: 'hsl(var(--primary-500))',
          900: 'hsl(var(--primary-900))',
        },
        // Data visualization colors
        viz: {
          blue: 'hsl(var(--viz-blue))',
          emerald: 'hsl(var(--viz-emerald))',
          amber: 'hsl(var(--viz-amber))',
          rose: 'hsl(var(--viz-rose))',
        }
      }
    }
  }
}
```

### Component Implementation
```tsx
// Example enhanced Button component
const buttonVariants = cva(
  "inline-flex items-center justify-center rounded-md font-medium transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-primary-500 focus-visible:ring-offset-2",
  {
    variants: {
      variant: {
        primary: "bg-primary-500 text-white hover:bg-primary-600",
        success: "bg-success-500 text-white hover:bg-success-600", 
        warning: "bg-warning-500 text-white hover:bg-warning-600",
        error: "bg-error-500 text-white hover:bg-error-600",
      }
    }
  }
);
```

---

## Usage Examples

### Dashboard Card Component
```tsx
<Card className="border-l-4 border-l-viz-blue">
  <CardHeader>
    <div className="flex items-center justify-between">
      <CardTitle className="text-lg font-semibold text-neutral-900">
        Revenue Overview
      </CardTitle>
      <Badge variant="success">+12.5%</Badge>
    </div>
    <CardDescription className="text-sm text-neutral-600">
      Compared to last month
    </CardDescription>
  </CardHeader>
  <CardContent>
    <div className="text-3xl font-bold text-neutral-900 mb-2">
      $284,590
    </div>
    <div className="text-sm text-success-600">
      ↗ $32,140 increase from last month
    </div>
  </CardContent>
</Card>
```

### Platform Integration Button
```tsx
<Button 
  variant="outline" 
  className="border-amazon text-amazon hover:bg-amazon hover:text-white"
>
  <AmazonIcon className="mr-2 h-4 w-4" />
  Connect Amazon
</Button>
```

This style guide ensures a cohesive, professional, and accessible design system that scales across your entire sales analytics platform while maintaining the data-first approach your users need.