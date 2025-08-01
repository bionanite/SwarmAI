# Sales Analytics Platform - Frontend

A modern, AI-powered sales analytics platform built with Next.js, TypeScript, and TailwindCSS. This frontend application provides comprehensive dashboards, real-time analytics, and intelligent insights for multi-platform e-commerce data.

## 🚀 Features

- **Multi-Source Integration**: Amazon, eBay, Google Ads, Website Analytics, Google Trends
- **Real-time Analytics**: Live ROI calculations and performance metrics
- **AI-Powered Insights**: Demand forecasting and product opportunity detection
- **Interactive Dashboards**: Customizable charts and visualizations
- **Responsive Design**: Mobile-first approach with dark/light mode support
- **Type Safety**: Full TypeScript implementation with strict type checking
- **Modern UI**: Built with TailwindCSS and Radix UI components

## 🛠️ Technology Stack

### Core Technologies
- **Next.js 14**: React framework with App Router
- **TypeScript**: Type-safe JavaScript development
- **TailwindCSS**: Utility-first CSS framework
- **React Query**: Data fetching and state management
- **Zod**: Schema validation and type inference

### UI Components
- **Radix UI**: Accessible component primitives
- **Lucide React**: Modern icon library
- **class-variance-authority**: Component variant management
- **tailwind-merge**: Utility class optimization

### Data Visualization
- **Recharts**: React charting library
- **Chart.js**: Flexible charting solution
- **D3.js**: Advanced data visualization

### Development Tools
- **ESLint**: Code linting and quality
- **Prettier**: Code formatting (configured)
- **Husky**: Git hooks (optional)

## 📁 Project Structure

```
src/
├── app/                    # Next.js App Router
│   ├── layout.tsx         # Root layout with providers
│   ├── page.tsx           # Home page
│   └── globals.css        # Global styles and CSS variables
├── components/
│   ├── ui/                # Reusable UI components
│   │   ├── Button.tsx     # Button component with variants
│   │   ├── Input.tsx      # Input component with validation
│   │   ├── Card.tsx       # Card components for layouts
│   │   ├── Table.tsx      # Data table with sorting/pagination
│   │   └── LoadingSpinner.tsx # Loading states and skeletons
│   ├── layout/            # Layout components
│   │   └── Layout.tsx     # Main layout components
│   ├── forms/             # Form components (to be added)
│   ├── charts/            # Chart components (to be added)
│   └── providers/         # React providers
│       └── QueryProvider.tsx # React Query setup
├── hooks/                 # Custom React hooks
│   ├── useAuth.ts         # Authentication state management
│   ├── useQuery.ts        # Data fetching hooks
│   ├── useLocalStorage.ts # Local storage management
│   └── useWebSocket.ts    # Real-time data connections
├── services/              # API services
│   └── api.ts             # API client and service functions
├── utils/                 # Utility functions
│   ├── cn.ts              # Class name utility
│   ├── formatters.ts      # Data formatting functions
│   └── validation.ts      # Form validation schemas
├── types/                 # TypeScript type definitions
│   └── index.ts           # Global type definitions
├── constants/             # Application constants
│   └── index.ts           # API endpoints, configs, etc.
└── config/                # Configuration files
    └── env.ts             # Environment configuration
```

## 🔧 Installation & Setup

### Prerequisites
- Node.js 18+ and npm
- Access to the backend API

### Installation

1. **Clone and install dependencies:**
   ```bash
   cd sales-analytics-frontend
   npm install
   ```

2. **Environment Configuration:**
   Create a `.env.local` file in the root directory:
   ```bash
   # API Configuration
   NEXT_PUBLIC_API_URL=http://localhost:8000/api/v1
   NEXT_PUBLIC_WS_URL=ws://localhost:8000

   # App Configuration
   NEXT_PUBLIC_APP_NAME="Sales Analytics Platform"
   NEXT_PUBLIC_APP_VERSION="1.0.0"

   # Feature Flags
   NEXT_PUBLIC_ENABLE_TRENDS_ANALYSIS=true
   NEXT_PUBLIC_ENABLE_AI_RECOMMENDATIONS=true
   NEXT_PUBLIC_ENABLE_REAL_TIME_UPDATES=true
   NEXT_PUBLIC_ENABLE_EXPORT_FEATURES=true
   ```

3. **Start the development server:**
   ```bash
   npm run dev
   ```

4. **Open your browser:**
   Navigate to [http://localhost:3000](http://localhost:3000)

## 🎨 Design System

### Color Palette
The application uses a comprehensive design system with CSS custom properties:

- **Primary**: `hsl(221.2 83.2% 53.3%)` - Main brand color
- **Secondary**: `hsl(210 40% 96%)` - Secondary actions
- **Muted**: `hsl(210 40% 96%)` - Subtle backgrounds
- **Destructive**: `hsl(0 84.2% 60.2%)` - Error states
- **Platform Colors**: 
  - Amazon: `#FF9900`
  - eBay: `#E53238`
  - Google: `#4285F4`

### Typography
- **Sans Serif**: Geist Sans (primary)
- **Monospace**: Geist Mono (code/data)

### Responsive Breakpoints
- **sm**: 640px
- **md**: 768px
- **lg**: 1024px
- **xl**: 1280px
- **2xl**: 1400px

## 🧩 Component Guidelines

### Button Component
```tsx
import { Button } from '@/components/ui/Button';

<Button variant="default" size="lg" loading={false}>
  Click me
</Button>
```

### Input Component
```tsx
import { Input } from '@/components/ui/Input';

<Input
  label="Email"
  type="email"
  error={errors.email}
  placeholder="Enter your email"
/>
```

### Table Component
```tsx
import { Table } from '@/components/ui/Table';

<Table
  data={salesData}
  columns={columns}
  loading={isLoading}
  pagination={pagination}
/>
```

## 🔌 API Integration

### Data Fetching
```tsx
import { useSalesData } from '@/hooks';

const { data, isLoading, error } = useSalesData({
  platform: 'amazon',
  date_range: { start_date: '2024-01-01', end_date: '2024-01-31' }
});
```

### Real-time Updates
```tsx
import { useLiveData } from '@/hooks';

const { isConnected, updates } = useLiveData();
```

## 🧪 Testing

### Running Tests
```bash
# Unit tests
npm run test

# Integration tests
npm run test:integration

# E2E tests
npm run test:e2e
```

### Test Structure
- **Unit Tests**: Component and utility function testing
- **Integration Tests**: API integration and data flow
- **E2E Tests**: Complete user workflows

## 📦 Build & Deployment

### Development Build
```bash
npm run dev
```

### Production Build
```bash
npm run build
npm start
```

### Static Export
```bash
npm run build
npm run export
```

### Docker Deployment
```dockerfile
FROM node:18-alpine
WORKDIR /app
COPY package*.json ./
RUN npm ci --only=production
COPY . .
RUN npm run build
EXPOSE 3000
CMD ["npm", "start"]
```

## 🔒 Security Considerations

- **Authentication**: JWT tokens with refresh mechanism
- **Authorization**: Role-based access control (RBAC)
- **Data Validation**: Zod schemas for all inputs
- **XSS Protection**: Input sanitization and CSP headers
- **HTTPS**: Enforced in production

## 🎯 Performance Optimization

- **Code Splitting**: React.lazy() and dynamic imports
- **Image Optimization**: Next.js Image component
- **Caching**: React Query with intelligent cache management
- **Bundle Analysis**: webpack-bundle-analyzer integration

## 🌐 Accessibility

- **WCAG 2.1 AA Compliance**: Full accessibility support
- **Screen Reader Support**: Proper ARIA labels and roles
- **Keyboard Navigation**: Full keyboard accessibility
- **Color Contrast**: Meets accessibility standards

## 🔄 Development Workflow

### Git Workflow
1. Feature branches from `main`
2. Pull requests for code review
3. Automated testing on PR
4. Squash and merge

### Code Standards
- **ESLint**: Enforced code quality rules
- **TypeScript**: Strict type checking
- **Prettier**: Consistent code formatting
- **Conventional Commits**: Standardized commit messages

## 📊 Monitoring & Analytics

- **Error Tracking**: Sentry integration (optional)
- **Performance Monitoring**: Web Vitals tracking
- **User Analytics**: Privacy-focused analytics
- **Real-time Monitoring**: WebSocket connection health

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## 📝 License

This project is proprietary software. All rights reserved.

## 🆘 Support

For technical support or questions:
- **Documentation**: See `/docs` folder
- **Issues**: GitHub Issues
- **Email**: support@salesanalytics.com

---

Built with ❤️ by the Sales Analytics Team