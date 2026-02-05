# Connect Client - System Architecture

## 🏗️ High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                         Load Balancer / CDN                          │
│                    (Nginx / CloudFlare / AWS ELB)                    │
└────────────┬────────────────────┬────────────────────┬───────────────┘
             │                    │                    │
    ┌────────▼────────┐  ┌────────▼─────────┐  ┌──────▼───────┐
    │   Frontend Web  │  │   Admin Panel    │  │  Mobile App  │
    │   (React SPA)   │  │   (React SPA)    │  │ (React Native)│
    └────────┬────────┘  └────────┬─────────┘  └──────┬───────┘
             │                    │                    │
             └────────────────────┴────────────────────┘
                                  │
                       ┌──────────▼──────────┐
                       │    API Gateway      │
                       │      (Nginx)        │
                       └──────────┬──────────┘
                                  │
             ┌────────────────────┴────────────────────┐
             │                                          │
    ┌────────▼─────────┐                    ┌─────────▼────────┐
    │   REST API       │                    │   GraphQL API    │
    │   Endpoints      │                    │   Endpoint       │
    └────────┬─────────┘                    └─────────┬────────┘
             │                                          │
             └──────────────────┬───────────────────────┘
                                │
                   ┌────────────▼────────────┐
                   │    Backend Services     │
                   │       (NestJS)          │
                   │                         │
                   │  ┌──────────────────┐  │
                   │  │ Auth Service     │  │
                   │  │ Geo Service      │  │
                   │  │ Jobs Service     │  │
                   │  │ Chat Service     │  │
                   │  │ Payments Service │  │
                   │  │ Notifications    │  │
                   │  └──────────────────┘  │
                   └─┬─────────┬────────┬───┘
                     │         │        │
      ┌──────────────┴┐  ┌─────▼────┐ ┌▼────────────┐
      │  PostgreSQL   │  │  Redis   │ │  Firebase   │
      │  + PostGIS    │  │ (Cache)  │ │   (Push)    │
      └───────────────┘  └──────────┘ └─────────────┘
```

---

## 📦 Component Breakdown

### 1. Frontend Layer

#### Web Application (React)
- **Technology**: React 18 + TypeScript + Vite
- **Routing**: TanStack Router (type-safe, file-based)
- **State Management**: TanStack Query (server state) + React Context (UI state)
- **UI Components**: Material-UI v5
- **Maps**: Leaflet + OpenStreetMap

**Key Features:**
- Client dashboard for job posting
- Worker dashboard for job browsing and bidding
- Real-time chat interface
- Job tracking and status updates
- Profile management
- Review and rating system

#### Mobile Application (React Native)
- **Technology**: React Native + TypeScript + Expo
- **Navigation**: React Navigation
- **Maps**: react-native-maps
- **Push Notifications**: Firebase Cloud Messaging

**Platform Support:**
- iOS 13+
- Android 8+

#### Desktop Application (Electron)
- **Technology**: Electron + React (reuses web components)
- **Platform Support**: Windows, macOS, Linux

#### Admin Panel (React)
- **Purpose**: Platform administration and monitoring
- **Features:**
  - User management (verification, suspension)
  - Job monitoring and dispute resolution
  - Analytics dashboard
  - System health monitoring
  - Geo-heatmap visualization

---

### 2. Backend Layer (NestJS)

#### Core Architecture Principles

**Modular Design:**
```
src/
├── modules/          # Domain-specific modules
│   ├── auth/        # Authentication & authorization
│   ├── users/       # User management
│   ├── geo/         # Geo-location services
│   ├── jobs/        # Job lifecycle management
│   ├── chat/        # Real-time communication
│   ├── payments/    # Payment processing
│   ├── notifications/  # Multi-channel notifications
│   ├── reviews/     # Rating system
│   ├── admin/       # Admin APIs
│   └── uploads/     # File handling
├── common/          # Shared utilities
│   ├── filters/     # Exception filters
│   ├── interceptors/  # Request/response interceptors
│   ├── guards/      # Auth & rate limiting guards
│   └── pipes/       # Validation pipes
├── config/          # Configuration
└── prisma/          # ORM & database
```

**Module Structure:**
```
module/
├── controllers/     # HTTP endpoints
├── services/        # Business logic
├── dto/            # Data Transfer Objects
├── entities/        # Domain models (optional)
├── guards/         # Module-specific guards
├── decorators/     # Custom decorators
└── module.ts       # Module definition
```

---

### 3. Database Layer

#### PostgreSQL + PostGIS

**Purpose**: Primary data store with geospatial capabilities

**Key Tables:**
- `users` - User accounts (CLIENT, WORKER, ADMIN)
- `worker_profiles` - Worker-specific data + location
- `jobs` - Job postings with location
- `bids` - Worker bids on jobs
- `messages` - Chat messages
- `transactions` - Payment records
- `reviews` - Ratings and reviews
- `notifications` - Notification queue

**PostGIS Usage:**
```sql
-- Worker location as geography point
current_location geography(Point, 4326)

-- Spatial index for fast queries
CREATE INDEX idx_worker_profiles_location
ON worker_profiles USING GIST (current_location);

-- Find workers within 20km
SELECT * FROM worker_profiles
WHERE ST_DWithin(
    current_location,
    ST_GeogFromText('SRID=4326;POINT(lon lat)'),
    20000  -- 20km in meters
);
```

**Performance Optimizations:**
- Spatial indexes (GIST) on location fields
- Composite indexes on frequently queried columns
- Connection pooling (Prisma)
- Query optimization with `EXPLAIN ANALYZE`

#### Redis

**Purpose**: Caching & job queues

**Use Cases:**
1. **Session Store**: JWT refresh tokens
2. **Cache Layer**:
   - User profiles (5 min TTL)
   - Worker availability (1 min TTL)
   - Nearby jobs cache (2 min TTL)
3. **Bull Queues**:
   - Email sending queue
   - Push notification queue
   - Analytics processing

---

### 4. Real-Time Communication

#### WebSocket Architecture (Socket.io)

**Connection Flow:**
```
1. Client connects with JWT token
2. Server validates token via middleware
3. Client joins room(s) - job-specific chat rooms
4. Messages persist to PostgreSQL
5. Messages broadcast to room members via WebSocket
```

**Events:**
```typescript
// Client → Server
socket.emit('join-room', { chatRoomId });
socket.emit('send-message', { content, type });
socket.emit('typing', { isTyping: true });
socket.emit('message-read', { messageId });

// Server → Client
socket.on('new-message', (message));
socket.on('user-typing', ({ userId, isTyping }));
socket.on('user-joined', ({ userId }));
socket.on('user-left', ({ userId }));
```

**Scalability:**
- Socket.io Redis adapter for multi-server support
- Room-based isolation (job-specific)
- Automatic reconnection handling

---

### 5. Geo-Location Services

#### PostGIS Spatial Queries

**Worker-Job Matching Algorithm:**
```typescript
1. Job is published with location (lat, lon)
2. Query PostGIS for workers within 20km:
   - Filter: availability = 'AVAILABLE'
   - Filter: user.status = 'ACTIVE'
   - Optional: skills match
3. Calculate distance for each worker
4. Sort by: rating DESC, distance ASC
5. Return top 50 workers
6. Send push notifications to matched workers
```

**SQL Query:**
```sql
SELECT
  wp.id,
  wp.user_id,
  u.first_name,
  u.last_name,
  wp.hourly_rate,
  wp.average_rating,
  (ST_Distance(wp.current_location, job_location) / 1000) as distance_km
FROM worker_profiles wp
INNER JOIN users u ON u.id = wp.user_id
WHERE
  wp.current_location IS NOT NULL
  AND wp.availability = 'AVAILABLE'
  AND u.status = 'ACTIVE'
  AND ST_DWithin(wp.current_location, job_location, 20000)
ORDER BY
  wp.average_rating DESC,
  distance_km ASC
LIMIT 50;
```

**Performance:**
- GIST spatial index: O(log n) lookup
- Target: <100ms for 20km radius query

---

### 6. Authentication & Authorization

#### JWT Token Strategy

**Access Token:**
- Lifetime: 15 minutes
- Payload: `{ userId, email, role }`
- Used for API authentication

**Refresh Token:**
- Lifetime: 7 days
- Stored in database with user reference
- Used to obtain new access token
- Revocable (logout functionality)

**OAuth 2.0 Integration:**
- Google OAuth for social login
- Passport.js strategies
- Automatic user creation on first login

#### Role-Based Access Control (RBAC)

**Roles:**
- `CLIENT`: Post jobs, accept bids, make payments
- `WORKER`: Browse jobs, submit bids, complete work
- `ADMIN`: Platform management, dispute resolution

**Guards:**
```typescript
@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(UserRole.ADMIN)
@Get('admin/users')
async adminListUsers() { ... }
```

---

### 7. Payment & Escrow System

#### Escrow Flow

```
1. Client posts job (DRAFT)
2. Client accepts worker bid → Job ASSIGNED
   └─→ System creates escrow transaction (HELD)
       - Amount: final_price
       - Status: HELD
3. Worker completes job → Job COMPLETED
   └─→ System releases payment:
       - Deduct platform fee (10%)
       - Create worker payment transaction
       - Mark escrow COMPLETED
4. If cancelled before completion:
   └─→ Refund client:
       - Create refund transaction
       - Mark escrow REFUNDED
```

**Transaction Guarantees:**
- ACID compliance via PostgreSQL transactions
- Idempotency keys for duplicate prevention
- Audit trail with timestamps

**Mock Payment Gateway:**
```typescript
class MockPaymentGatewayService {
  // Simulates Stripe-like API
  processPayment(amount, paymentMethod) {
    // Configurable success/failure rate
    // Returns mock transaction ID
  }
}
```

---

### 8. Notification System

#### Multi-Channel Delivery

**Architecture:**
```
Event Trigger → Notification Service → Channel Router
                                          ├─→ Push (Firebase)
                                          ├─→ Email (NodeMailer)
                                          ├─→ SMS (Mock)
                                          └─→ In-App (Database)
```

**Event-Driven:**
- Bull queues for async processing
- Retry logic for failed deliveries
- Template system for emails

**Notification Types:**
- `JOB_POSTED` - Worker: New job in your area
- `JOB_ASSIGNED` - Worker: You've been assigned
- `BID_RECEIVED` - Client: New bid on your job
- `BID_ACCEPTED` - Worker: Your bid was accepted
- `JOB_COMPLETED` - Client: Worker marked job complete
- `PAYMENT_RECEIVED` - Worker: Payment received
- `MESSAGE_RECEIVED` - Both: New chat message
- `REVIEW_RECEIVED` - Both: New review posted

---

### 9. Monitoring & Observability

#### Metrics Collection (Prometheus)

**Instrumentation:**
- Request rate, latency, errors (by endpoint)
- Database query performance
- Redis cache hit/miss rate
- WebSocket connection count
- Queue processing times

**Example Metrics:**
```
http_requests_total{method="GET", endpoint="/api/v1/jobs", status="200"}
http_request_duration_seconds{endpoint="/api/v1/jobs", quantile="0.95"}
database_query_duration_seconds{query="find_workers_in_radius"}
websocket_connections_active
```

#### Dashboards (Grafana)

**Pre-configured:**
1. API Performance Dashboard
2. Database Metrics Dashboard
3. Redis Dashboard
4. Job Processing Dashboard
5. System Resources Dashboard

#### Alerts (Prometheus Alertmanager)

**Critical Alerts:**
- Service down (>2 minutes)
- High error rate (>5%)
- High API latency (p95 >1s)
- Database connection pool exhausted
- Redis memory >90%

---

## 🔒 Security Architecture

### Defense in Depth

**Layer 1: Network**
- Rate limiting (Nginx + Redis)
- DDoS protection (CloudFlare)
- Firewall rules (only ports 80, 443)

**Layer 2: Application**
- Input validation (class-validator)
- SQL injection prevention (Prisma parameterized queries)
- XSS prevention (sanitize user input)
- CSRF protection (SameSite cookies)

**Layer 3: Authentication**
- bcrypt password hashing (12 rounds)
- JWT with short expiry
- Refresh token rotation
- Rate limiting on auth endpoints

**Layer 4: Authorization**
- Role-based access control
- Resource ownership validation
- Least privilege principle

**Layer 5: Data**
- Encryption at rest (database)
- Encryption in transit (TLS 1.3)
- PII data handling (GDPR compliant)
- Regular backups

---

## 📈 Scalability Strategy

### Horizontal Scaling

**Stateless Services:**
- Backend API pods (3-10 replicas with HPA)
- Session stored in Redis (shared)
- File uploads to S3 (not local disk)

**Database Scaling:**
- Read replicas for read-heavy operations
- Connection pooling (PgBouncer)
- Query optimization and caching

**Caching Strategy:**
- Redis cache for hot data
- CDN for static assets
- API response caching (conditional)

### Performance Targets

- API response time: p95 <200ms, p99 <500ms
- Geo-query time: <100ms for 20km radius
- WebSocket latency: <50ms
- Database query time: p95 <50ms
- Uptime: 99.9% (8.76 hours downtime/year)

---

## 🚀 Deployment Architecture

### Production Environment

**Kubernetes Cluster:**
- 3+ nodes (HA setup)
- Backend: 3-10 pods (auto-scaling)
- PostgreSQL: StatefulSet with persistent storage
- Redis: StatefulSet with AOF persistence

**CI/CD Pipeline (GitHub Actions):**
```
1. Code push/PR
2. Run tests (unit + integration + e2e)
3. Build Docker images
4. Push to registry
5. Deploy to staging (auto)
6. Manual approval
7. Deploy to production (blue-green)
8. Health checks
9. Rollback if needed
```

**Backup Strategy:**
- Database: Daily automated backups (7-day retention)
- Redis: AOF + RDB snapshots
- File uploads: S3 versioning enabled

---

## 📚 Technology Decisions

### Why NestJS?
- Modular architecture scales with team size
- Built-in support for DI, testing, validation
- TypeScript first-class support
- Active community and ecosystem

### Why PostgreSQL + PostGIS?
- ACID transactions critical for payments
- PostGIS best-in-class for geospatial queries
- Mature, battle-tested, excellent tooling

### Why Prisma?
- Type-safe database access
- Auto-generated TypeScript types
- Migration management built-in
- Query performance on par with raw SQL

### Why Redis?
- Sub-millisecond latency for cache
- Built-in pub/sub for queues
- Widely adopted, stable

### Why Socket.io?
- Automatic reconnection handling
- Fallback to long-polling
- Room-based message routing
- Production-ready scaling with Redis adapter

---

## 🔄 System Workflows

### Job Creation to Completion

```
1. CLIENT: Create job (DRAFT)
2. CLIENT: Publish job (PUBLISHED)
   └─→ Trigger geo-matching
   └─→ Notify nearby workers (Push)
3. WORKER: Submit bid (BIDDING)
   └─→ Notify client (Push + Email)
4. CLIENT: Accept bid (ASSIGNED)
   └─→ Create escrow transaction (HELD)
   └─→ Create chat room
   └─→ Notify worker (Push + Email)
5. WORKER: Start job (IN_PROGRESS)
   └─→ Notify client (Push)
6. WORKER: Complete job (COMPLETED)
   └─→ Release payment to worker
   └─→ Notify client (Push + Email)
7. CLIENT & WORKER: Post reviews
   └─→ Update average ratings
```

---

**Document Version**: 1.0
**Last Updated**: 2024-02-05
