// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title KipuBank
 * @author Musani Ruelas
 * @notice Bóveda simple para depósitos/retiros de ETH con límites seguros.
 * @dev Cumple con patrón Checks-Effects-Interactions y usa errores personalizados.
 */
contract KipuBank {
    // ==========
    // Errores
    // ==========

    /// @notice Se lanzó una operación con monto cero.
    error ZeroAmount();

    /// @notice El depósito excede el límite global del banco.
    /// @param requested Monto solicitado a depositar.
    /// @param remaining Monto restante disponible antes de alcanzar el tope global.
    error BankCapExceeded(uint256 requested, uint256 remaining);

    /// @notice El retiro solicitado excede el límite fijo por transacción.
    /// @param requested Monto solicitado a retirar.
    /// @param limit Límite máximo permitido por transacción.
    error ExceedsPerTxLimit(uint256 requested, uint256 limit);

    /// @notice El usuario no cuenta con saldo suficiente en su bóveda.
    /// @param requested Monto solicitado a retirar.
    /// @param available Saldo disponible del usuario.
    error InsufficientVaultBalance(uint256 requested, uint256 available);

    /// @notice Falló la transferencia nativa.
    error NativeTransferFailed();

    /// @notice Los parámetros de despliegue no son válidos.
    /// @param param Nombre del parámetro inválido.
    error InvalidParameter(string param);

    /// @notice Depósitos directos (receive/fallback) no permitidos: usar deposit().
    error UseDepositFunction();

    // Constantes / Inmutables

    /**
     * @notice Tope global de fondos (en wei) que el banco puede recibir.
     * @dev Inmutable: se establece en el constructor.
     */
    uint256 public immutable bankCap;

    /**
     * @notice Límite máximo (en wei) que puede retirarse por transacción.
     * @dev Inmutable: se establece en el constructor.
     */
    uint256 public immutable withdrawCap;

    // Estado
    /**
     * @notice Total actual de fondos (en wei) depositados en el banco.
     * @dev Se incrementa/decrementa en depósitos/retiros exitosos.
     */
    uint256 public bankTotal;

    /**
     * @notice Saldo (en wei) de cada usuario en su bóveda personal.
     */
    mapping(address => uint256) public vault;

    /**
     * @notice Contador global de depósitos exitosos.
     */
    uint256 public totalDepositsCount;

    /**
     * @notice Contador global de retiros exitosos.
     */
    uint256 public totalWithdrawalsCount;

    /**
     * @notice Contador de depósitos por usuario.
     */
    mapping(address => uint256) public depositCountBy;

    /**
     * @notice Contador de retiros por usuario.
     */
    mapping(address => uint256) public withdrawCountBy;

    /**
     * @notice Candado simple anti-reentrancy.
     * @dev Ligero y local al contrato; evita reentradas en withdraw().
     */
    uint256 private locked;

    // ==========
    // Eventos
    // ==========

    /**
     * @notice Emite cuando un usuario deposita fondos en su bóveda.
     * @param account Dirección del depositante.
     * @param amount Monto depositado (wei).
     * @param newBalance Nuevo saldo de la bóveda del usuario (wei).
     */
    event Deposited(
        address indexed account,
        uint256 amount,
        uint256 newBalance
    );

    /**
     * @notice Emite cuando un usuario retira fondos de su bóveda.
     * @param account Dirección del titular.
     * @param amount Monto retirado (wei).
     * @param newBalance Nuevo saldo de la bóveda del usuario (wei).
     */
    event Withdrawn(
        address indexed account,
        uint256 amount,
        uint256 newBalance
    );

    // Modificadores
    /**
     * @notice Exige que el monto sea mayor que cero.
     * @param amount Monto a validar.
     */
    modifier nonZero(uint256 amount) {
        if (amount == 0) revert ZeroAmount();
        _;
    }

    /**
     * @notice Previene reentrancia en funciones críticas.
     */
    modifier nonReentrant() {
        if (locked == 1) revert NativeTransferFailed(); // reutilizamos por simplicidad
        locked = 1;
        _;
        locked = 0;
    }

    // Constructor

    /**
     * @notice Crea el banco con sus límites fijos.
     * @param _bankCap Tope global de depósitos (wei). Debe ser > 0.
     * @param _withdrawCap Límite fijo por retiro (wei). Debe ser > 0.
     */
    constructor(uint256 _bankCap, uint256 _withdrawCap) {
        if (_bankCap == 0) revert InvalidParameter("bankCap");
        if (_withdrawCap == 0) revert InvalidParameter("withdrawCap");
        bankCap = _bankCap;
        withdrawCap = _withdrawCap;
    }

    // Funciones de interacción
    /**
     * @notice Deposita ETH en tu bóveda personal.
     * @dev CEI: checks -> effects -> interactions (no hay interacción externa aquí).
     * @custom:security Emite evento y actualiza contadores.
     */
    function deposit() external payable nonZero(msg.value) {
        uint256 remaining = bankCap - bankTotal;
        if (msg.value > remaining) {
            revert BankCapExceeded(msg.value, remaining);
        }

        // effects
        bankTotal += msg.value;
        uint256 newBalance = vault[msg.sender] + msg.value;
        vault[msg.sender] = newBalance;

        unchecked {
            totalDepositsCount += 1;
            depositCountBy[msg.sender] += 1;
        }

        // event
        emit Deposited(msg.sender, msg.value, newBalance);
    }

    /**
     * @notice Retira ETH desde tu bóveda personal respetando el límite por transacción.
     * @param amount Monto a retirar (wei).
     * @dev CEI + nonReentrant + transferencia segura vía call.
     */
    function withdraw(uint256 amount) external nonZero(amount) nonReentrant {
        if (amount > withdrawCap) {
            revert ExceedsPerTxLimit(amount, withdrawCap);
        }

        uint256 balance = vault[msg.sender];
        if (amount > balance) {
            revert InsufficientVaultBalance(amount, balance);
        }

        // effects
        vault[msg.sender] = balance - amount;
        bankTotal -= amount;

        unchecked {
            totalWithdrawalsCount += 1;
            withdrawCountBy[msg.sender] += 1;
        }

        // interactions
        _safeTransferNative(payable(msg.sender), amount);

        emit Withdrawn(msg.sender, amount, vault[msg.sender]);
    }

    // Vistas

    /**
     * @notice Obtiene el saldo de una bóveda.
     * @param account Dirección a consultar.
     * @return balance Saldo (en wei) del usuario.
     */
    function getVaultBalance(
        address account
    ) external view returns (uint256 balance) {
        balance = vault[account];
    }

    /**
     * @notice Retorna el cupo restante del banco antes de alcanzar el tope global.
     * @return remaining Cupo restante (wei).
     */
    function getRemainingCap() external view returns (uint256 remaining) {
        remaining = bankCap - bankTotal;
    }

    // Internas / Privadas
    /**
     * @notice Transfiere ETH de forma segura.
     * @param to Destinatario.
     * @param amount Monto (wei).
     * @dev Usa call y revierte si falla.
     */
    function _safeTransferNative(address payable to, uint256 amount) private {
        (bool ok, ) = to.call{value: amount}("");
        if (!ok) revert NativeTransferFailed();
    }

    // Receive / Fallback
    /// @notice No se aceptan depósitos directos. Usar deposit().
    receive() external payable {
        revert UseDepositFunction();
    }

    /// @notice Fallback no aceptado.
    fallback() external payable {
        revert UseDepositFunction();
    }
}
