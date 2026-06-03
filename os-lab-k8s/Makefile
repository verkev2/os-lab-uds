# ============================================================
#  Laboratorio OS en Kubernetes — UAJS / Ing. Sistemas
#  Docente: Jaider Enrique Reyes Herazo
#  Materia: Sistemas Operativos
# ============================================================

CLUSTER_NAME   := os-lab
NAMESPACE      := os-lab
MANIFEST_DIR   := k8s
VERIFY_SCRIPT  := scripts/verify_lab.sh

.PHONY: all cluster-up deploy verify clean cluster-down status help

## ── Objetivo principal ──────────────────────────────────────
all: cluster-up deploy
	@echo ""
	@echo "╔══════════════════════════════════════════════════╗"
	@echo "║   ✅  Laboratorio OS-Lab desplegado con éxito    ║"
	@echo "║   Ejecuta:  make status   para ver los Pods      ║"
	@echo "║   Ejecuta:  make verify   para validar criterios ║"
	@echo "╚══════════════════════════════════════════════════╝"

## ── Clúster local con kind ──────────────────────────────────
cluster-up:
	@echo "▶  Verificando dependencias (kind, kubectl)..."
	@command -v kind    >/dev/null 2>&1 || (echo "❌ 'kind' no encontrado. Instala: https://kind.sigs.k8s.io/"; exit 1)
	@command -v kubectl >/dev/null 2>&1 || (echo "❌ 'kubectl' no encontrado."; exit 1)
	@echo "▶  Creando clúster kind '$(CLUSTER_NAME)'..."
	@kind get clusters 2>/dev/null | grep -q "^$(CLUSTER_NAME)$$" \
	  && echo "   ℹ️  El clúster ya existe — saltando creación." \
	  || kind create cluster --name $(CLUSTER_NAME) --config k8s/kind-config.yaml
	@echo "▶  Configurando contexto kubectl..."
	@kubectl cluster-info --context kind-$(CLUSTER_NAME)
	@echo "✅  Clúster listo."

## ── Despliegue de manifiestos ────────────────────────────────
deploy:
	@echo "▶  Creando namespace '$(NAMESPACE)'..."
	@kubectl create namespace $(NAMESPACE) --dry-run=client -o yaml | kubectl apply -f -
	@echo "▶  Aplicando manifiestos de Pods..."
	@kubectl apply -f $(MANIFEST_DIR)/pods/ -n $(NAMESPACE)
	@echo "▶  Esperando que todos los Pods estén Running (máx 3 min)..."
	@kubectl wait --for=condition=Ready pod --all -n $(NAMESPACE) --timeout=180s \
	  && echo "✅  Todos los Pods en estado Ready." \
	  || (echo "⚠️  Tiempo agotado. Revisa: kubectl describe pod -n $(NAMESPACE)"; exit 1)

## ── Estado general ───────────────────────────────────────────
status:
	@echo "═══════════════════════════════════════"
	@echo "  Pods en namespace: $(NAMESPACE)"
	@echo "═══════════════════════════════════════"
	@kubectl get pods -n $(NAMESPACE) -o wide
	@echo ""
	@echo "  Nodos del clúster:"
	@kubectl get nodes -o wide

## ── Script de verificación ───────────────────────────────────
verify:
	@chmod +x $(VERIFY_SCRIPT)
	@bash $(VERIFY_SCRIPT)

## ── Limpieza de recursos ─────────────────────────────────────
clean:
	@echo "▶  Eliminando recursos en namespace '$(NAMESPACE)'..."
	@kubectl delete -f $(MANIFEST_DIR)/pods/ -n $(NAMESPACE) --ignore-not-found
	@kubectl delete namespace $(NAMESPACE) --ignore-not-found
	@echo "✅  Namespace y Pods eliminados."

## ── Destrucción del clúster ──────────────────────────────────
cluster-down:
	@echo "▶  Eliminando clúster kind '$(CLUSTER_NAME)'..."
	@kind delete cluster --name $(CLUSTER_NAME)
	@echo "✅  Clúster eliminado."

## ── Ayuda ─────────────────────────────────────────────────────
help:
	@echo ""
	@echo "  Laboratorio OS en Kubernetes — Comandos disponibles"
	@echo "  ─────────────────────────────────────────────────────"
	@echo "  make cluster-up    Crea el clúster kind local"
	@echo "  make deploy        Despliega todos los Pods de distros"
	@echo "  make all           cluster-up + deploy (recomendado)"
	@echo "  make status        Muestra estado de Pods y nodos"
	@echo "  make verify        Ejecuta rúbrica de verificación"
	@echo "  make clean         Elimina Pods y namespace"
	@echo "  make cluster-down  Destruye el clúster kind"
	@echo ""
