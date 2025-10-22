# 🏦 KipuBank

**KipuBank** es un contrato inteligente desarrollado en Solidity que permite a los usuarios **depositar y retirar ETH de manera segura**, con límites configurables y buenas prácticas de seguridad.
Forma parte del examen del **Módulo 2 – ETH Kipu**, donde se aplican principios reales de programación segura en la blockchain.

---

## 🚀 Descripción del proyecto

KipuBank funciona como una **bóveda personal descentralizada**, donde cada usuario puede:

- Depositar **tokens nativos (ETH)** en su propia bóveda.
- Retirar fondos, respetando un **límite fijo por transacción** (`withdrawCap`).
- Contribuir a un **límite global del banco** (`bankCap`), que restringe el total de depósitos permitidos.

Cada operación genera **eventos** (`Deposited`, `Withdrawn`) y actualiza contadores globales y por usuario, permitiendo trazabilidad total dentro del contrato.

---

## 🧩 Características principales

- ✅ **Depósitos y retiros seguros** de ETH.
- 🔒 **Límites configurables** (por transacción y global).
- ⚙️ **Errores personalizados** en lugar de `require()` con mensajes, para gas eficiente.
- 🧱 **Patrón Checks-Effects-Interactions** aplicado en las funciones críticas.
- 🧠 **Modificador `nonReentrant`** para evitar reentrancia.
- 🗂️ **Eventos y contadores** para auditar operaciones.
- 📚 **Comentarios NatSpec** para documentación clara.
- 🧰 **Variables `immutable`** para mayor eficiencia y seguridad.

---

## 🛠️ Estructura del repositorio

```
kipu-bank/
│
├── contracts/
│   └── KipuBank.sol        # Contrato principal
│
└── README.md               # Este archivo
```

---

## 💡 Interacción con el contrato

### 📥 Depositar ETH

```solidity
kipuBank.deposit{value: 1 ether}();
```

- Aumenta tu saldo interno (`vault[msg.sender]`).
- Emite el evento `Deposited`.

---

### 💸 Retirar ETH

```solidity
kipuBank.withdraw(0.5 ether);
```

- Verifica que no excedas tu saldo ni el `withdrawCap`.
- Emite el evento `Withdrawn`.

---

### 🔍 Consultar información

```solidity
kipuBank.getVaultBalance(address);
kipuBank.getRemainingCap();
```

---

## 🔒 Seguridad implementada

- Uso del patrón **Checks-Effects-Interactions (CEI)**.
- **Reentrancy guard** con un candado local.
- **Transferencias seguras** usando `call{value:}`.
- **Errores personalizados** en lugar de `require` string → optimiza gas.
- Bloqueo de depósitos directos (`receive()` / `fallback()`).

---

## 🧾 Ejemplo de despliegue

| Parámetro         | Valor ejemplo                                                                                              |
| ----------------- | ---------------------------------------------------------------------------------------------------------- |
| `bankCap`         | `1000000000 wei`                                                                                           |
| `withdrawCap`     | `1000000 wei`                                                                                              |
| **Testnet usada** | Sepolia (Ethereum)                                                                                         |
| **Dirección**     | `0xBD9991eb6cd703de5CCF440bd65317d9C90d7248`                                                               |
| **Verificación**  | ✓ [Revisalo en Etherscan](https://sepolia.etherscan.io/address/0xbd9991eb6cd703de5ccf440bd65317d9c90d7248) |

---

## 📚 Requisitos de evaluación

✔ Contrato desplegado y verificado
✔ Errores personalizados
✔ Eventos y modificadores
✔ Funciones `external`, `private`, `view`
✔ Documentación NatSpec
✔ Repositorio GitHub con código y README claro

---

## 📜 Licencia

Este proyecto está bajo la licencia **MIT**.
Puedes usarlo, modificarlo y distribuirlo libremente siempre que mantengas el crédito al autor original.
