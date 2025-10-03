# 🌾 AgriShield: Decentralized Parametric Crop Insurance on Bitcoin

AgriShield is a **Bitcoin-native, parametric crop insurance protocol** built on the [Stacks](https://stacks.co/) Layer 2 smart contract platform. Designed to mitigate agricultural risks from climate volatility, AgriShield automates policy creation, weather-triggered payouts, and transparent claims processing through Clarity smart contracts.

## 🚀 Overview

AgriShield enables farmers to purchase crop insurance policies that automatically trigger payouts based on real-world weather conditions — verified through oracles, satellite data, and IoT sensors. The protocol leverages **parametric insurance models**, ensuring that payouts are determined by pre-agreed thresholds (e.g., rainfall < 10mm) rather than traditional loss assessment.

Key advantages:

* 🧠 **Smart contract-based automation** eliminates manual claims.
* 📡 **On-chain weather verification** using oracle data, satellite NDVI, and sensor readings.
* 💸 **Investor-backed risk pools** provide underwriting capital with real returns.
* 🌍 **Smallholder and enterprise support** for inclusive agricultural finance.
* 🔒 **Bitcoin security** via Stacks Layer 2.

---

## 🧱 System Architecture

```
                      +--------------------+
                      |   Farmers/Users    |
                      +---------+----------+
                                |
                                v
                      +--------------------+
                      |  Clarity Smart     |
                      |  Contracts (Stacks)|
                      +---------+----------+
                                |
        +-----------------------+----------------------+
        |                       |                      |
        v                       v                      v
+---------------+     +-----------------+     +------------------+
| Weather Oracle|     |   Risk Pools    |     | Satellite & IoT  |
| Submissions   |     | (Investors)     |     | Data Verifiers   |
+---------------+     +-----------------+     +------------------+
```

---

## 📄 Smart Contract Modules

### 1. **Policy Management**

* `create-insurance-policy`: Farmers create policies based on crop type, farm location, and desired coverage.
* Dynamic premium calculation using `calculate-premium` based on:

  * Historical loss data
  * Climate risk multipliers
  * Seasonal adjustments
* Weather triggers defined during policy creation (e.g., drought, flood, temperature extremes).

### 2. **Weather Data & Oracle Interaction**

* `submit-weather-data`: Oracle-authorized input for weather conditions.
* `verify-sensor-data`: Augments weather reports with satellite NDVI and IoT soil moisture data.
* Reports are timestamped and verified for on-chain trust.

### 3. **Claims Processing**

* `process-insurance-claim`: Initiated manually or via automation.
* `check-automatic-triggers`: Evaluates conditions and processes claims automatically if triggers are met.
* Payouts are calculated based on predefined parametric conditions.

### 4. **Investment Pools**

* `create-investment-pool`: Admin creates decentralized capital pools.
* `invest-in-pool`: Investors contribute STX to underwrite risk.
* Pools track capital, coverage, and returns.

### 5. **Admin & Risk Calibration**

* `update-risk-factors`: Admin-defined parameters that influence premium pricing.
* Geographically and crop-specific risk data can be adjusted over time.

---

## 🗃️ Key Storage Maps

| Map Name             | Purpose                                                              |
| -------------------- | -------------------------------------------------------------------- |
| `insurance-policies` | Stores active and past insurance policies.                           |
| `weather-reports`    | Holds oracle-submitted weather data keyed by location and timestamp. |
| `insurance-claims`   | Tracks all submitted and processed claims.                           |
| `investment-pools`   | Stores details of risk capital pools and participating investors.    |
| `risk-factors`       | Holds base rates and multipliers for premium calculation.            |

---

## 🔄 Data Flow (Claims Lifecycle)

1. **Farmer registers a policy**

   * Triggers premium calculation via `calculate-premium`.
   * STX premium paid into contract.

2. **Weather event occurs**

   * Oracle submits weather report → `submit-weather-data`.
   * Data can be enhanced by `verify-sensor-data`.

3. **Trigger evaluation**

   * Automatically: via `check-automatic-triggers`.
   * Manually: via `process-insurance-claim`.

4. **Payout issued**

   * Smart contract transfers payout (e.g., 50%) to farmer wallet.
   * Policy status updated; platform metrics adjusted.

---

## 📊 Platform Metrics

Accessible via `get-platform-stats`:

* Total policies issued
* Active policies
* Total premiums collected
* Total payouts made
* Real-time loss ratio (claims vs premiums)

---

## ⚙️ Setup & Usage

This contract is designed to be deployed on the [Stacks blockchain](https://docs.stacks.co/).

### 🧪 Testing

Test using [Clarinet](https://docs.hiro.so/clarinet/get-started):

```bash
clarinet test
```

Ensure all contract interactions — policy creation, data submission, claims — are fully covered.

### 🚀 Deployment

1. Configure contract ownership and deploy via Clarinet or Hiro Wallet CLI.
2. Set oracle keys and initial risk parameters via admin functions.

---

## 🔐 Security Considerations

* Only the contract owner can:

  * Submit weather data
  * Update risk factors
  * Create investment pools
* All STX transfers are safeguarded via `try!` with `stx-transfer?`.
* `unwrap!` and `asserts!` ensure strict validation for state-changing operations.

---

## 🌍 Impact

AgriShield brings decentralized finance and climate resilience to the fields of farmers, especially in regions where:

* Traditional insurance is inaccessible
* Claims are delayed or denied
* Climate risks are escalating

By enabling **transparent**, **instant**, and **trustless** payouts, AgriShield empowers farmers with certainty in uncertain times.

---

## 📬 Contact & Contribution

For contributions or inquiries:

* Developers: [Stacks Clarity SDK](https://docs.stacks.co/write-smart-contracts/clarity-overview)
* Questions: Open issues or submit PRs
* Community: [Stacks Discord](https://discord.gg/stacks)
