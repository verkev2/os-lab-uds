#!/usr/bin/env bash
# =============================================================
#  verify_lab.sh — Rúbrica automatizada del Laboratorio OS
#  UAJS | Sistemas Operativos | Docente: J. E. Reyes Herazo
# =============================================================
set -euo pipefail

NS="os-lab"
PODS=("ubuntu" "debian" "alpine" "centos" "kali")
TOTAL=0
MAX=6   # puntos automáticos verificables (el resto requiere evidencia manual)

# ── Colores ────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
CYAN='\033[0;36m'; BOLD='\033[1m'; NC='\033[0m'

pass() { echo -e "  ${GREEN}✅ PASS${NC}  $1"; ((TOTAL++)) || true; }
fail() { echo -e "  ${RED}❌ FAIL${NC}  $1"; }
warn() { echo -e "  ${YELLOW}⚠️  WARN${NC}  $1"; }
info() { echo -e "  ${CYAN}ℹ️  INFO${NC}  $1"; }

banner() {
  echo ""
  echo -e "${BOLD}${CYAN}══════════════════════════════════════════════════${NC}"
  echo -e "${BOLD}${CYAN}  $1${NC}"
  echo -e "${BOLD}${CYAN}══════════════════════════════════════════════════${NC}"
}

# ── Verificar dependencias ─────────────────────────────────────
banner "PRE-REQUISITOS"
for cmd in kubectl kind; do
  if command -v "$cmd" &>/dev/null; then
    pass "$cmd disponible ($(command -v $cmd))"
  else
    fail "$cmd NO encontrado — instala antes de continuar"
    exit 1
  fi
done

# ── Criterio 1: Clúster y Pods Running ────────────────────────
banner "CRITERIO 1 — Despliegue del Clúster y Pods"
echo ""

# Verificar clúster kind activo
if kind get clusters 2>/dev/null | grep -q "^os-lab$"; then
  pass "Clúster kind 'os-lab' activo"
else
  fail "Clúster kind 'os-lab' no encontrado — ejecuta: make cluster-up"
  exit 1
fi

# Verificar namespace
if kubectl get namespace "$NS" &>/dev/null; then
  pass "Namespace '$NS' existe"
else
  fail "Namespace '$NS' no encontrado — ejecuta: make deploy"
  exit 1
fi

echo ""
info "Estado de Pods en namespace '$NS':"
kubectl get pods -n "$NS" -o wide 2>/dev/null || true
echo ""

PODS_RUNNING=0
PODS_FAILED=0
for pod in "${PODS[@]}"; do
  STATUS=$(kubectl get pod "$pod" -n "$NS" -o jsonpath='{.status.phase}' 2>/dev/null || echo "NotFound")
  READY=$(kubectl get pod "$pod" -n "$NS" -o jsonpath='{.status.containerStatuses[0].ready}' 2>/dev/null || echo "false")
  if [[ "$STATUS" == "Running" && "$READY" == "true" ]]; then
    pass "Pod '$pod' → Running/Ready"
    ((PODS_RUNNING++))
  elif [[ "$STATUS" == "Running" ]]; then
    warn "Pod '$pod' → Running pero NOT Ready aún"
    ((PODS_FAILED++))
  else
    fail "Pod '$pod' → Estado: $STATUS"
    ((PODS_FAILED++))
  fi
done

echo ""
if [[ $PODS_RUNNING -eq ${#PODS[@]} ]]; then
  pass "Criterio 1 completo: ${#PODS[@]}/${#PODS[@]} Pods Running/Ready [1.0 pt]"
elif [[ $PODS_RUNNING -ge 3 ]]; then
  warn "Criterio 1 parcial: $PODS_RUNNING/${#PODS[@]} Pods Running [0.5 pt]"
else
  fail "Criterio 1 insuficiente: $PODS_RUNNING/${#PODS[@]} Pods Running [0.0 pt]"
fi

# ── Criterio 2: Identificación del SO ─────────────────────────
banner "CRITERIO 2 — Identificación del SO (cat /etc/os-release)"
echo ""
VERIFIED_OS=0
for pod in ubuntu debian alpine; do
  echo -e "${CYAN}▶ Pod: $pod${NC}"
  if kubectl exec "$pod" -n "$NS" -- cat /etc/os-release 2>/dev/null | grep -E "^(NAME|VERSION)=" | head -3; then
    pass "$pod → /etc/os-release accesible"
    ((VERIFIED_OS++))
  else
    fail "$pod → no se pudo leer /etc/os-release"
  fi
  echo ""
done

if [[ $VERIFIED_OS -ge 3 ]]; then
  pass "Criterio 2 completo: $VERIFIED_OS/3 SOs identificados [0.5 pt]"
else
  fail "Criterio 2 incompleto: $VERIFIED_OS/3 SOs verificados"
fi

# ── Criterio 3: Gestores de Paquetes ──────────────────────────
banner "CRITERIO 3 — Gestores de Paquetes"
echo ""
info "Verificando que los gestores estén disponibles en cada Pod..."

declare -A MANAGERS=(
  [ubuntu]="apt-get"
  [debian]="apt-get"
  [alpine]="apk"
  [centos]="dnf microdnf"
  [kali]="apt-get"
)

PKG_OK=0
for pod in "${!MANAGERS[@]}"; do
  STATUS=$(kubectl get pod "$pod" -n "$NS" -o jsonpath='{.status.phase}' 2>/dev/null || echo "NotFound")
  if [[ "$STATUS" != "Running" ]]; then
    warn "Pod '$pod' no está Running — omitiendo"
    continue
  fi
  MGR=$(echo "${MANAGERS[$pod]}" | awk '{print $1}')
  if kubectl exec "$pod" -n "$NS" -- which "$MGR" &>/dev/null 2>&1; then
    pass "$pod → gestor '$MGR' disponible"
    ((PKG_OK++))
  else
    # Intentar segundo gestor si hay
    MGR2=$(echo "${MANAGERS[$pod]}" | awk '{print $2}')
    if [[ -n "$MGR2" ]] && kubectl exec "$pod" -n "$NS" -- which "$MGR2" &>/dev/null 2>&1; then
      pass "$pod → gestor '$MGR2' disponible"
      ((PKG_OK++))
    else
      fail "$pod → no se encontró gestor de paquetes"
    fi
  fi
done

echo ""
if [[ $PKG_OK -ge 4 ]]; then
  pass "Criterio 3 completo: gestores verificados en $PKG_OK distros [1.0 pt]"
elif [[ $PKG_OK -ge 2 ]]; then
  warn "Criterio 3 parcial: gestores verificados en $PKG_OK distros [0.5 pt]"
else
  fail "Criterio 3 incompleto: $PKG_OK distros con gestor verificado"
fi

# ── Criterio 4: Procesos — PID 1 ──────────────────────────────
banner "CRITERIO 4 — Procesos: PID 1 (ausencia de systemd)"
echo ""
PID1_OK=0
for pod in ubuntu debian alpine; do
  STATUS=$(kubectl get pod "$pod" -n "$NS" -o jsonpath='{.status.phase}' 2>/dev/null || echo "NotFound")
  [[ "$STATUS" != "Running" ]] && continue

  echo -e "${CYAN}▶ Pod: $pod — PID 1:${NC}"
  PID1=$(kubectl exec "$pod" -n "$NS" -- ps -p 1 -o comm= 2>/dev/null || echo "unknown")
  echo "     PID 1 = $PID1"

  if [[ "$PID1" != "systemd" && "$PID1" != "unknown" ]]; then
    pass "$pod → PID 1 = '$PID1' (no systemd — correcto en contenedores)"
    ((PID1_OK++))
  else
    warn "$pod → PID 1 = '$PID1'"
  fi
done

echo ""
[[ $PID1_OK -ge 3 ]] \
  && pass "Criterio 4 completo: PID 1 verificado en $PID1_OK Pods [0.5 pt]" \
  || warn "Criterio 4 parcial: $PID1_OK Pods verificados"

# ── Criterio 5: Usuarios ──────────────────────────────────────
banner "CRITERIO 5 — Usuario 'estudiante' en /etc/passwd"
echo ""
USER_OK=0
for pod in ubuntu debian alpine; do
  STATUS=$(kubectl get pod "$pod" -n "$NS" -o jsonpath='{.status.phase}' 2>/dev/null || echo "NotFound")
  [[ "$STATUS" != "Running" ]] && continue

  if kubectl exec "$pod" -n "$NS" -- grep "^estudiante:" /etc/passwd &>/dev/null 2>&1; then
    pass "$pod → usuario 'estudiante' existe en /etc/passwd"
    ((USER_OK++))
  else
    fail "$pod → usuario 'estudiante' NO encontrado"
  fi
done

echo ""
[[ $USER_OK -ge 2 ]] \
  && pass "Criterio 5 completo: usuario creado en $USER_OK Pods [0.5 pt]" \
  || fail "Criterio 5 incompleto: $USER_OK Pods con usuario"

# ── Criterio 7: Red básica ────────────────────────────────────
banner "CRITERIO 7 — Red: ping y curl"
echo ""
NET_OK=0
for pod in ubuntu debian; do
  STATUS=$(kubectl get pod "$pod" -n "$NS" -o jsonpath='{.status.phase}' 2>/dev/null || echo "NotFound")
  [[ "$STATUS" != "Running" ]] && continue

  echo -e "${CYAN}▶ Pod: $pod — prueba de red${NC}"
  # Ping al gateway del clúster
  if kubectl exec "$pod" -n "$NS" -- ping -c 1 -W 3 8.8.8.8 &>/dev/null 2>&1; then
    pass "$pod → ping a 8.8.8.8 exitoso"
    ((NET_OK++))
  elif kubectl exec "$pod" -n "$NS" -- curl -sf --max-time 5 https://example.com -o /dev/null &>/dev/null 2>&1; then
    pass "$pod → curl a https://example.com exitoso"
    ((NET_OK++))
  else
    warn "$pod → no hay conectividad externa (puede ser restricción de kind)"
  fi
done

echo ""
[[ $NET_OK -ge 1 ]] \
  && pass "Criterio 7 verificado: $NET_OK Pods con red [0.5 pt]" \
  || warn "Criterio 7: sin conectividad externa (revisa DNS del clúster)"

# ── Criterio 9: Limpieza ──────────────────────────────────────
banner "CRITERIO 8 — Script de verificación ejecutado"
pass "verify_lab.sh ejecutado exitosamente [0.5 pt]"

# ── Resumen final ─────────────────────────────────────────────
banner "RESUMEN DE VERIFICACIÓN AUTOMÁTICA"
echo ""
echo -e "  ${BOLD}Criterios verificados automáticamente: $TOTAL / $MAX${NC}"
echo ""
echo -e "  ${YELLOW}Criterios que requieren evidencia manual (rúbrica del docente):${NC}"
echo "  ─────────────────────────────────────────────────────────────"
echo "  📋 Criterio 3  (tabla comparativa de gestores)          → 1.0 pt"
echo "  📋 Criterio 6  (comparación /bin vs /usr/bin, du -sh)   → 0.5 pt"
echo "  📋 Criterio 9  (make clean + make cluster-down)         → 0.5 pt"
echo "  📋 Criterio 10 (reflexión comparativa de distros)       → 0.5 pt"
echo ""
echo -e "  ${BOLD}Total posible automático:  ${TOTAL}/${MAX} criterios OK${NC}"
echo -e "  ${BOLD}Nota: ejecuta 'make clean && make cluster-down' al finalizar${NC}"
echo ""
