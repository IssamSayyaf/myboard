#!/bin/bash
# =============================================================================
# Key Generation Script for STM32MP1 Boot Signing
# =============================================================================
#
# This script generates all keys needed for the STM32MP1 secure boot chain:
#
#   1. ECDSA P-256 key pair  — Signs TF-A (BL2) and FIP (OP-TEE + U-Boot)
#   2. RSA 2048 key pair     — Signs the Linux kernel (FIT image in U-Boot)
#
# USAGE:
#   cd files/keys
#   ./generate-keys.sh
#
# OUTPUT:
#   stm32mp15/privateKey00.pem   — ECDSA private key (TF-A + FIP signing)
#   stm32mp15/publicKey00.pem    — ECDSA public key  (burned into OTP or used by TF-A)
#   fit/dev.key                  — RSA private key    (kernel FIT image signing)
#   fit/dev.crt                  — RSA certificate    (kernel FIT image verification)
#
# WARNING:
#   - Keep private keys SECRET. Never commit them to git.
#   - For production, use a Hardware Security Module (HSM).
#   - The password "music4music" is for tutorial only. Change it in production.
#
# =============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
KEY_PASSWORD="music4music"

echo "=============================================="
echo " STM32MP1 Boot Signing Key Generation"
echo "=============================================="

# -------------------------------------------------------
# 1. ECDSA P-256 Key Pair (TF-A + FIP signing)
# -------------------------------------------------------
echo ""
echo "[1/2] Generating ECDSA P-256 key pair for TF-A and FIP..."

ECDSA_DIR="${SCRIPT_DIR}/stm32mp15"
mkdir -p "${ECDSA_DIR}"

# Generate ECDSA private key (encrypted with password)
openssl ecparam -name prime256v1 -genkey | \
    openssl ec -aes256 -passout pass:${KEY_PASSWORD} \
    -out "${ECDSA_DIR}/privateKey00.pem"

# Extract public key
openssl ec -in "${ECDSA_DIR}/privateKey00.pem" \
    -passin pass:${KEY_PASSWORD} \
    -pubout -out "${ECDSA_DIR}/publicKey00.pem"

echo "  -> Private key: ${ECDSA_DIR}/privateKey00.pem"
echo "  -> Public key:  ${ECDSA_DIR}/publicKey00.pem"

# -------------------------------------------------------
# 2. RSA 2048 Key Pair (Kernel FIT image signing)
# -------------------------------------------------------
echo ""
echo "[2/2] Generating RSA 2048 key pair for kernel FIT image..."

FIT_DIR="${SCRIPT_DIR}/fit"
mkdir -p "${FIT_DIR}"

# Generate RSA private key
openssl genrsa -out "${FIT_DIR}/dev.key" 2048

# Generate self-signed certificate
openssl req -batch -new -x509 \
    -key "${FIT_DIR}/dev.key" \
    -out "${FIT_DIR}/dev.crt" \
    -subj "/CN=STM32MP1 Kernel Signing Key/O=Issam/C=FR" \
    -days 3650

echo "  -> Private key:  ${FIT_DIR}/dev.key"
echo "  -> Certificate:  ${FIT_DIR}/dev.crt"

# -------------------------------------------------------
# Summary
# -------------------------------------------------------
echo ""
echo "=============================================="
echo " Key generation complete!"
echo "=============================================="
echo ""
echo "ECDSA keys (TF-A + FIP):"
echo "  Private: stm32mp15/privateKey00.pem"
echo "  Public:  stm32mp15/publicKey00.pem"
echo "  Password: ${KEY_PASSWORD}"
echo ""
echo "RSA keys (Kernel FIT):"
echo "  Private: fit/dev.key"
echo "  Certificate: fit/dev.crt"
echo ""
echo "Next steps:"
echo "  1. Install STM32_SigningTool_CLI from STM32CubeProgrammer"
echo "  2. Uncomment SIGN_ENABLE block in issam-distro.conf"
echo "  3. Rebuild: kas build kas.yml"
echo ""
echo "WARNING: Keep private keys secret! Add keys/ to .gitignore"
