# CONNECT CLIENT

> **Production-Ready Hyperlocal Workforce Platform**
>
> Uber/DoorDash-class system for connecting verified local workers to clients within a 20km radius using real-time geo-matching, secure communication, and resilient job orchestration.

[![Node.js](https://img.shields.io/badge/Node.js-18+-green.svg)](https://nodejs.org/)
[![TypeScript](https://img.shields.io/badge/TypeScript-5.0-blue.svg)](https://www.typescriptlang.org/)
[![NestJS](https://img.shields.io/badge/NestJS-10-red.svg)](https://nestjs.com/)
[![React](https://img.shields.io/badge/React-18-blue.svg)](https://reactjs.org/)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-15-blue.svg)](https://www.postgresql.org/)

---

## 🎯 Overview

**Connect Client** is a full-stack, production-ready platform that enables seamless connections between clients and local service workers. The system implements:

- ✅ **Real-time Geo-Matching**: 20km radius worker-job matching using PostGIS
- ✅ **Secure Authentication**: OAuth 2.0 + JWT with refresh tokens and RBAC
- ✅ **Job Lifecycle Management**: Complete workflow from posting to completion
- ✅ **Real-Time Communication**: WebSocket-based chat between clients and workers
- ✅ **Payment Escrow**: Mock payment system with Stripe-ready architecture
- ✅ **Multi-Channel Notifications**: Push (Firebase), Email, SMS
- ✅ **Admin Control Plane**: Comprehensive dashboard for platform management
- ✅ **Multi-Platform**: Web, Mobile (React Native), Desktop (Electron)

---

## 🚀 Quick Start

### Using Docker (Recommended)

```bash
# Clone repository
git clone <repository-url>
cd connect_client

# Copy environment files
cp backend/.env.example backend/.env

# Start all services
cd infrastructure/docker
docker-compose up -d

# Run migrations
docker-compose exec backend npx prisma migrate deploy

# Seed database (optional)
docker-compose exec backend npm run prisma:seed
```

**Access:**
- Backend API: http://localhost:3000
- API Docs: http://localhost:3000/api/docs
- Frontend Web: http://localhost:5173
- Admin Panel: http://localhost:5174
- Grafana: http://localhost:3001

### Local Development

```bash
# Install dependencies
npm run install:all

# Start PostgreSQL & Redis
docker-compose -f infrastructure/docker/docker-compose.yml up postgres redis -d

# Setup backend
cd backend
cp .env.example .env
npx prisma migrate dev
npx prisma generate
npm run start:dev

# Start frontend (new terminal)
cd frontend-web
npm install
npm run dev
```

---

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────┐
│             Load Balancer (Nginx)                   │
└──────────┬──────────────────┬───────────────────────┘
           │                  │
    ┌──────▼────────┐  ┌──────▼────────┐
    │  Frontend Web │  │  Admin Panel  │
    │    (React)    │  │    (React)    │
    └──────┬────────┘  └──────┬────────┘
           └──────────┬────────┘
                      │
           ┌──────────▼──────────┐
           │    Backend API      │
           │     (NestJS)        │
           │  • REST + GraphQL   │
           │  • WebSockets       │
           └─────┬─────┬─────────┘
                 │     │
     ┌───────────┴┐  ┌─┴──────────┐  ┌──────────┐
     │ PostgreSQL │  │   Redis    │  │ Firebase │
     │ + PostGIS  │  │ (Cache/Q)  │  │  (Push)  │
     └────────────┘  └────────────┘  └──────────┘
```

---

## 🛠️ Tech Stack

### Backend
- **Node.js** 18+ with **TypeScript** 5.0+
- **NestJS** 10 (modular architecture)
- **PostgreSQL** 15 + **PostGIS** 3.3 (geospatial)
- **Redis** 7 (caching & queues)
- **Prisma** 5 (type-safe ORM)
- **Socket.io** 4 (WebSockets)
- **Bull** 4 (job queues)
- **Passport** + **JWT** (auth)

### Frontend
- **React** 18 + **TypeScript** (Web, Admin)
- **React Native** (Mobile)
- **Electron** (Desktop)
- **TanStack** Router + Query
- **Material-UI** v5
- **Leaflet** / react-native-maps

### Infrastructure
- **Docker** + Docker Compose
- **Kubernetes** (production)
- **Nginx** (API gateway)
- **GitHub Actions** (CI/CD)
- **Prometheus** + **Grafana** (monitoring)

---

## ✨ Features

### Core Modules

#### 1. Authentication & Authorization
- Email/password registration with validation
- JWT access (15min) + refresh tokens (7 days)
- OAuth 2.0 (Google)
- Role-based access control (CLIENT, WORKER, ADMIN)
- bcrypt password hashing (12 rounds)

#### 2. Geo-Location & Matching
- Real-time worker location tracking (PostGIS)
- 20km radius job-worker matching
- ST_DWithin spatial queries (<100ms)
- Distance calculation in kilometers
- Availability states (AVAILABLE, BUSY, OFFLINE)

#### 3. Job Lifecycle Engine
- States: DRAFT → PUBLISHED → BIDDING → ASSIGNED → IN_PROGRESS → COMPLETED
- Client job posting with location
- Worker bidding system
- Job start/complete tracking
- Cancellation with refund logic

#### 4. Real-Time Communication
- WebSocket-based chat (Socket.io)
- Chat rooms per job
- Message persistence
- Read receipts & typing indicators
- Media upload support

#### 5. Payment & Escrow
- Mock payment gateway (Stripe-ready)
- Escrow on assignment
- Payment release on completion
- Platform fee calculation (10%)
- ACID-compliant transactions

#### 6. Notifications
- Multi-channel (Push, Email, SMS)
- Firebase Cloud Messaging
- NodeMailer for emails
- Bull queues for async delivery

#### 7. Reviews & Ratings
- Mutual reviews (client ↔ worker)
- 1-5 star rating system
- Average rating calculation
- Review validation

#### 8. Admin Control Plane
- User management (suspend, verify)
- Job monitoring dashboard
- Dispute resolution
- Analytics & reporting
- System health metrics

---

## 📁 Project Structure

```
connect_client/
├── backend/                 # NestJS API
│   ├── src/modules/        # Feature modules
│   ├── prisma/             # Database schema
│   └── Dockerfile
├── frontend-web/           # React web app
├── frontend-mobile/        # React Native
├── frontend-desktop/       # Electron
├── admin-web/              # Admin panel
├── shared/                 # Shared types
├── infrastructure/         # DevOps
│   ├── docker/
│   ├── kubernetes/
│   ├── nginx/
│   └── monitoring/
└── .github/workflows/      # CI/CD
```

---

## 🌐 API Documentation

**Base URL:** `http://localhost:3000/api/v1`
**Swagger Docs:** http://localhost:3000/api/docs

### Key Endpoints

**Authentication**
```
POST   /api/v1/auth/register
POST   /api/v1/auth/login
POST   /api/v1/auth/refresh
GET    /api/v1/auth/me
```

**Jobs**
```
POST   /api/v1/jobs
GET    /api/v1/jobs/:id
POST   /api/v1/jobs/:id/publish
POST   /api/v1/jobs/:id/bids
```

**Geo-Location**
```
PUT    /api/v1/geo/location
GET    /api/v1/geo/workers/nearby
GET    /api/v1/geo/jobs/nearby
```

**Payments**
```
POST   /api/v1/payments/escrow
POST   /api/v1/payments/release
```

**WebSocket Events**
```javascript
socket.emit('join-room', { chatRoomId });
socket.emit('send-message', { content });
socket.on('new-message', (message) => {});
```

---

## 🧪 Testing

```bash
# Backend tests
cd backend
npm test                # Unit tests
npm run test:e2e        # E2E tests
npm run test:cov        # Coverage

# Frontend tests
cd frontend-web
npm test
```

---

## 🚢 Deployment

### Docker Production

```bash
docker-compose -f infrastructure/docker/docker-compose.yml build
NODE_ENV=production docker-compose up -d
```

### Kubernetes

```bash
kubectl apply -f infrastructure/kubernetes/
kubectl get pods
kubectl logs -f deployment/backend
```

### Critical Environment Variables

```bash
DATABASE_URL=postgresql://user:pass@host:5432/db
REDIS_URL=redis://host:6379
JWT_SECRET=<strong-random-string>
FIREBASE_PROJECT_ID=<project-id>
NODE_ENV=production
```

---

## 📊 Monitoring

- **Prometheus**: http://localhost:9090
- **Grafana**: http://localhost:3001 (admin/admin)

Metrics collected:
- API latency & error rates
- Database query performance
- WebSocket connections
- Queue job processing

---

## 🤝 Contributing

1. Fork the repository
2. Create feature branch (`git checkout -b feature/amazing`)
3. Commit changes (`git commit -m 'Add feature'`)
4. Push to branch (`git push origin feature/amazing`)
5. Open Pull Request

---

## 📄 License

MIT License - see [LICENSE](LICENSE) file

---

**Built by the Connect Client Team**
*Connecting local talent with opportunities, one job at a time.*
