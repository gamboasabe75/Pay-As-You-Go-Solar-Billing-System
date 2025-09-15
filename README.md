# ⚡ Pay-As-You-Go Solar Billing System

> 🌞 Micropayments unlock prepaid energy delivered by smart meters for off-grid homes

## 📖 Overview

A blockchain-based solar energy billing system that enables prepaid energy purchases with automated consumption tracking and time-locked refunds. Perfect for off-grid communities requiring flexible, transparent energy access.

## ✨ Features

- 🏠 **User Registration** - Register with personalized smart meter
- 💰 **Prepaid Energy** - Purchase energy credits with STX tokens  
- ⚡ **Smart Consumption** - Automated energy usage tracking
- 🧾 **Digital Receipts** - Immutable consumption records
- ⏰ **Time-Locked Refunds** - Refund unused credits within 144 blocks
- 🔧 **Meter Management** - Update rates and toggle meter status

## 🚀 Quick Start

### Prerequisites
- Clarinet CLI installed
- STX testnet tokens

### Installation
```bash
git clone <repository-url>
cd Pay-As-You-Go-Solar-Billing-System
clarinet console
```

## 📋 Contract Functions

### 🔐 Public Functions

#### `register-user`
Register as a new user with a smart meter
```clarity
(contract-call? .Pay-As-You-Go-Solar-Billing-System register-user u100)
```
- `meter-rate`: Energy cost per unit (in microSTX)

#### `purchase-energy`
Buy prepaid energy credits
```clarity
(contract-call? .Pay-As-You-Go-Solar-Billing-System purchase-energy u1000000)
```
- `amount`: STX amount to spend on energy credits

#### `consume-energy`
Record energy consumption from your meter
```clarity
(contract-call? .Pay-As-You-Go-Solar-Billing-System consume-energy u10)
```
- `energy-units`: Units of energy consumed

#### `request-refund`
Get refund for unused energy credits (within 144 blocks)
```clarity
(contract-call? .Pay-As-You-Go-Solar-Billing-System request-refund)
```

#### `update-meter-rate`
Update your meter's energy rate
```clarity
(contract-call? .Pay-As-You-Go-Solar-Billing-System update-meter-rate u150)
```

#### `toggle-meter-status`
Enable/disable your smart meter
```clarity
(contract-call? .Pay-As-You-Go-Solar-Billing-System toggle-meter-status)
```

### 📊 Read-Only Functions

#### `get-user-account`
View user account details
```clarity
(contract-call? .Pay-As-You-Go-Solar-Billing-System get-user-account 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### `get-smart-meter`
View smart meter information
```clarity
(contract-call? .Pay-As-You-Go-Solar-Billing-System get-smart-meter u1)
```

#### `get-consumption-receipt`
Retrieve consumption receipt
```clarity
(contract-call? .Pay-As-You-Go-Solar-Billing-System get-consumption-receipt 'ST1... u12345)
```

## 💡 Usage Example

```clarity
;; 1. Register as a user with 100 microSTX per energy unit
(contract-call? .Pay-As-You-Go-Solar-Billing-System register-user u100)

;; 2. Purchase 1 STX worth of energy credits
(contract-call? .Pay-As-You-Go-Solar-Billing-System purchase-energy u1000000)

;; 3. Consume 5 units of energy (costs 500 microSTX)
(contract-call? .Pay-As-You-Go-Solar-Billing-System consume-energy u5)

;; 4. Check your account balance
(contract-call? .Pay-As-You-Go-Solar-Billing-System get-user-account tx-sender)

;; 5. Request refund for unused credits (if within 144 blocks)
(contract-call? .Pay-As-You-Go-Solar-Billing-System request-refund)
```

## 🏗️ Architecture

- **Smart Meters**: Individual energy monitoring devices
- **Prepaid System**: Pay-before-use energy access
- **Blockchain Receipts**: Immutable consumption records
- **Time-Locked Refunds**: 144-block refund window
- **Rate Management**: Flexible pricing per meter

## 🔒 Security Features

- Principal-based access control
- Balance validation before consumption
- Time-locked refund deadlines
- Meter ownership verification

## 📈 Error Codes

- `u400` - Invalid amount
- `u401` - Not authorized
- `u402` - Insufficient funds
- `u403` - Refund expired
- `u404` - Meter not found

## 🧪 Testing

Run tests using Clarinet:
```bash
clarinet test
```

## 🤝 Contributing

1. Fork the repository
2. Create feature branch
3. Add tests for new functionality
4. Submit pull request

## 📄 License

MIT License - see LICENSE file for details

---

⚡ **Empowering off-grid communities with blockchain-based energy access** 🌍
