# 🐧 Laboratorio OS en Kubernetes
### Sistemas Operativos — UAJS | Ing. de Sistemas
**Docente:** Jaider Enrique Reyes Herazo  
**Herramientas:** kind · kubectl · Docker · Linux  
**Duración estimada:** 120 minutos

---

## 📋 Tabla de Contenido

1. [Prerrequisitos](#1-prerrequisitos)
2. [Estructura del proyecto](#2-estructura-del-proyecto)
3. [Paso a paso — Criterio 1: Clúster y Pods](#3-criterio-1--despliegue-del-clúster-y-pods)
4. [Criterio 2: Identificación del SO](#4-criterio-2--identificación-del-so)
5. [Criterio 3: Gestores de paquetes](#5-criterio-3--gestores-de-paquetes)
6. [Criterio 4: Procesos y PID 1](#6-criterio-4--procesos-y-monitoreo)
7. [Criterio 5: Usuarios y permisos](#7-criterio-5--usuarios-y-permisos)
8. [Criterio 6: Estructura de directorios](#8-criterio-6--estructura-de-directorios)
9. [Criterio 7: Red básica](#9-criterio-7--red-básica)
10. [Criterio 8: Script de verificación](#10-criterio-8--script-de-verificación)
11. [Criterio 9: Limpieza](#11-criterio-9--limpieza-del-laboratorio)
12. [Criterio 10: Reflexión comparativa](#12-criterio-10--reflexión-comparativa)
13. [Tabla de evidencias para entregar](#13-tabla-de-evidencias)

---

## 1. Prerrequisitos

### 1.1 Software requerido

| Herramienta | Versión mínima | Instalación |
|-------------|---------------|-------------|
| Docker Desktop / Engine | 24.x | https://docs.docker.com/engine/install/ |
| kind | 0.22+ | https://kind.sigs.k8s.io/ |
| kubectl | 1.29+ | https://kubernetes.io/docs/tasks/tools/ |
| make | cualquiera | Incluido en Linux/macOS; Windows: choco install make |
| git | 2.x | https://git-scm.com/ |

### 1.2 Instalación rápida en Ubuntu/Debian (host)

```bash
# Docker
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER && newgrp docker

# kind
curl -Lo ./kind https://kind.sigs.k8s.io/dl/v0.23.0/kind-linux-amd64
chmod +x ./kind && sudo mv ./kind /usr/local/bin/kind

# kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
chmod +x kubectl && sudo mv kubectl /usr/local/bin/

# Verificar instalaciones
kind version && kubectl version --client && docker --version
```

### 1.3 Verificación de Docker

```bash
# Docker debe estar en ejecución antes de cualquier comando kind
docker ps
# Si falla: sudo systemctl start docker
```

---

## 2. Estructura del Proyecto

```
os-lab-k8s/
├── Makefile                     ← Orquestador principal (make all, make verify)
├── LAB-GUIDE.md                 ← Esta guía
├── k8s/
│   ├── kind-config.yaml         ← Configuración del clúster local
│   └── pods/
│       ├── ubuntu-pod.yaml      ← Pod Ubuntu 22.04
│       ├── debian-pod.yaml      ← Pod Debian 12
│       ├── alpine-pod.yaml      ← Pod Alpine 3.19 (el más ligero)
│       ├── centos-pod.yaml      ← Pod Rocky Linux 9 (equivalente CentOS)
│       └── kali-pod.yaml        ← Pod Kali Linux rolling
└── scripts/
    └── verify_lab.sh            ← Rúbrica automatizada
```

Clona o copia el repositorio y entra al directorio:

```bash
cd os-lab-k8s
```

---

## 3. Criterio 1 — Despliegue del Clúster y Pods

**Puntaje:** 1.0 pt | **Evidencia:** `kubectl get pods -n os-lab`

### Paso 1 — Levantar el clúster kind

```bash
make cluster-up
```

**Salida esperada:**
```
▶  Creando clúster kind 'os-lab'...
Creating cluster "os-lab" ...
 ✓ Ensuring node image (kindest/node:v1.30.0)
 ✓ Preparing nodes
 ✓ Writing configuration
 ✓ Starting control-plane
 ✓ Installing CNI
 ✓ Installing StorageClass
✅  Clúster listo.
```

### Paso 2 — Desplegar todos los Pods

```bash
make deploy
```

**Salida esperada:**
```
▶  Creando namespace 'os-lab'...
▶  Aplicando manifiestos de Pods...
pod/ubuntu created
pod/debian created
pod/alpine created
pod/centos created
pod/kali created
▶  Esperando que todos los Pods estén Running (máx 3 min)...
✅  Todos los Pods en estado Ready.
```

> ⏳ **Nota:** La primera vez puede tomar 2–5 minutos porque descarga las imágenes de Docker Hub.

### Paso 3 — Verificar estado

```bash
# Opción A — usando Make
make status

# Opción B — directamente con kubectl
kubectl get pods -n os-lab -o wide
```

**Salida esperada (evidencia requerida 📸):**
```
NAME     READY   STATUS    RESTARTS   AGE   IP           NODE
ubuntu   1/1     Running   0          45s   10.244.1.5   os-lab-worker
debian   1/1     Running   0          45s   10.244.1.6   os-lab-worker
alpine   1/1     Running   0          44s   10.244.1.7   os-lab-worker
centos   1/1     Running   0          44s   10.244.1.8   os-lab-worker
kali     1/1     Running   0          43s   10.244.1.9   os-lab-worker
```

> ✅ **Toma captura de pantalla** — esta es la evidencia del Criterio 1.

---

## 4. Criterio 2 — Identificación del SO

**Puntaje:** 0.5 pt | **Evidencia:** salida de `cat /etc/os-release` y `uname -a`

Accede interactivamente a cada Pod con `kubectl exec`:

### Ubuntu

```bash
kubectl exec -it ubuntu -n os-lab -- bash

# Dentro del contenedor:
cat /etc/os-release
uname -a
hostname
exit
```

### Debian

```bash
kubectl exec -it debian -n os-lab -- bash

cat /etc/os-release
uname -a
exit
```

### Alpine

```bash
kubectl exec -it alpine -n os-lab -- sh   # ← Alpine usa sh, no bash por defecto

cat /etc/os-release
uname -a
exit
```

### CentOS / Rocky Linux

```bash
kubectl exec -it centos -n os-lab -- bash

cat /etc/os-release
uname -a
cat /etc/redhat-release   # específico de RHEL-based
exit
```

### Kali Linux

```bash
kubectl exec -it kali -n os-lab -- bash

cat /etc/os-release
uname -a
exit
```

> 📊 **Completa esta tabla en tu informe:**

| Pod | NAME (os-release) | VERSION_ID | Kernel (uname -r) |
|-----|------------------|------------|-------------------|
| ubuntu | Ubuntu | 22.04 | *(compartido del host)* |
| debian | Debian GNU/Linux | 12 | *(compartido del host)* |
| alpine | Alpine Linux | 3.19.x | *(compartido del host)* |
| centos | Rocky Linux | 9.x | *(compartido del host)* |
| kali | Kali GNU/Linux | Rolling | *(compartido del host)* |

> 💡 **Concepto clave:** Todos los contenedores comparten el kernel del nodo host (kind). Por eso `uname -r` muestra el mismo kernel en todos los Pods.

---

## 5. Criterio 3 — Gestores de Paquetes

**Puntaje:** 1.0 pt | **Evidencia:** instalación de vim/nano + tabla comparativa

### Ubuntu / Debian (apt-get)

```bash
kubectl exec -it ubuntu -n os-lab -- bash

# Actualizar índice e instalar vim
apt-get update
apt-get install -y vim

# Verificar instalación
which vim
vim --version | head -1
exit
```

```bash
kubectl exec -it debian -n os-lab -- bash
apt-get update && apt-get install -y nano
which nano && nano --version
exit
```

### Alpine (apk)

```bash
kubectl exec -it alpine -n os-lab -- sh

# apk NO usa update antes de install de forma separada
apk add vim

which vim
vim --version | head -1
exit
```

### CentOS / Rocky (dnf / microdnf)

```bash
kubectl exec -it centos -n os-lab -- bash

# Rocky minimal usa microdnf (versión ligera de dnf)
microdnf install -y vim-minimal
which vim
exit
```

### Kali (apt-get — igual que Debian)

```bash
kubectl exec -it kali -n os-lab -- bash
apt-get update && apt-get install -y nano
which nano
exit
```

### 📊 Tabla comparativa (completa en tu informe)

| Distro | Gestor | Actualizar índice | Instalar paquete | Eliminar | Buscar |
|--------|--------|------------------|-----------------|---------|--------|
| Ubuntu/Debian | apt-get | `apt-get update` | `apt-get install -y PKG` | `apt-get remove PKG` | `apt-cache search PKG` |
| Alpine | apk | *(integrado)* | `apk add PKG` | `apk del PKG` | `apk search PKG` |
| Rocky/CentOS | dnf/microdnf | `dnf check-update` | `dnf install -y PKG` | `dnf remove PKG` | `dnf search PKG` |
| Kali | apt-get | `apt-get update` | `apt-get install -y PKG` | `apt-get remove PKG` | `apt-cache search PKG` |

---

## 6. Criterio 4 — Procesos y Monitoreo

**Puntaje:** 0.5 pt | **Evidencia:** `ps aux`, `top`, PID 1 identificado

### Ver todos los procesos

```bash
kubectl exec -it ubuntu -n os-lab -- bash
ps aux
```

### Ver PID 1 específicamente

```bash
# En Ubuntu
kubectl exec ubuntu -n os-lab -- ps -p 1 -o pid,comm,args

# En Alpine
kubectl exec alpine -n os-lab -- ps -p 1 -o pid,comm

# En CentOS
kubectl exec centos -n os-lab -- ps -p 1 -o pid,comm,args
```

**Salida esperada:**
```
  PID COMMAND         COMMAND
    1 sh              /bin/sh -c apt-get update... tail -f /dev/null
```

### top interactivo

```bash
kubectl exec -it ubuntu -n os-lab -- bash
top
# Presiona 'q' para salir
```

### 📊 Tabla de PID 1 (completa en tu informe)

| Pod | PID 1 | Comando | ¿Es systemd? | Explicación |
|-----|-------|---------|-------------|-------------|
| ubuntu | 1 | sh | ❌ No | Los contenedores no tienen init completo |
| debian | 1 | sh | ❌ No | PID 1 = el CMD del Dockerfile / args |
| alpine | 1 | sh | ❌ No | Alpine tampoco incluye systemd |

> 💡 **Explica:** ¿Por qué no existe systemd en los contenedores? ¿Qué implicaciones tiene esto para el manejo de servicios? *(responde en tu reflexión)*

---

## 7. Criterio 5 — Usuarios y Permisos

**Puntaje:** 0.5 pt | **Evidencia:** grep en /etc/passwd

El usuario `estudiante` ya fue creado automáticamente en el Pod al arrancar. Verifica:

```bash
# Verificar en Ubuntu
kubectl exec ubuntu -n os-lab -- grep "^estudiante:" /etc/passwd

# Verificar en Debian
kubectl exec debian -n os-lab -- grep "^estudiante:" /etc/passwd

# Verificar en Alpine
kubectl exec alpine -n os-lab -- grep "^estudiante:" /etc/passwd
```

**Salida esperada:**
```
estudiante:x:1001:1001::/home/estudiante:/bin/bash
```

### Crear usuario manualmente si no existe

```bash
kubectl exec -it ubuntu -n os-lab -- bash

# Crear usuario con directorio home
useradd -m -s /bin/bash miusuario

# Asignar contraseña
echo "miusuario:clave123" | chpasswd

# Verificar
grep miusuario /etc/passwd
ls -la /home/miusuario
id miusuario
exit
```

### Explorar permisos

```bash
kubectl exec -it ubuntu -n os-lab -- bash

# Permisos del directorio home
ls -la /home/

# Cambiar permisos de un archivo
touch /tmp/archivo_lab.txt
chmod 644 /tmp/archivo_lab.txt
ls -la /tmp/archivo_lab.txt

# Ver octal
stat -c "%a %n" /tmp/archivo_lab.txt
exit
```

---

## 8. Criterio 6 — Estructura de Directorios

**Puntaje:** 0.5 pt | **Evidencia:** comparación /bin vs /usr/bin, tamaño de imagen

### Comparar /bin y /usr/bin

```bash
# En Ubuntu (Debian moderno — /bin es symlink a /usr/bin)
kubectl exec ubuntu -n os-lab -- bash -c "ls -la /bin | head -5"
kubectl exec ubuntu -n os-lab -- bash -c "ls /bin | wc -l"
kubectl exec ubuntu -n os-lab -- bash -c "ls /usr/bin | wc -l"
kubectl exec ubuntu -n os-lab -- bash -c "file /bin"   # "symbolic link to usr/bin"
```

```bash
# En Alpine (/bin y /usr/bin son separados — imagen minimal)
kubectl exec alpine -n os-lab -- sh -c "ls /bin | wc -l"
kubectl exec alpine -n os-lab -- sh -c "ls /usr/bin | wc -l"
kubectl exec alpine -n os-lab -- sh -c "file /bin"
```

### Tamaño del sistema de archivos raíz

```bash
# Ubuntu
kubectl exec ubuntu -n os-lab -- du -sh / 2>/dev/null | tail -1

# Alpine
kubectl exec alpine -n os-lab -- du -sh / 2>/dev/null | tail -1

# Debian
kubectl exec debian -n os-lab -- du -sh / 2>/dev/null | tail -1
```

### Comparar tamaños de imagen (desde el host)

```bash
docker images | grep -E "(ubuntu|debian|alpine|kali|rocky)"
```

### 📊 Tabla de tamaños (completa en tu informe)

| Distro | Imagen Docker | Tamaño imagen | du -sh / | /bin archivos | /usr/bin archivos |
|--------|--------------|--------------|----------|--------------|-----------------|
| Ubuntu 22.04 | ubuntu:22.04 | ~77 MB | | | |
| Debian 12 slim | debian:12-slim | ~75 MB | | | |
| Alpine 3.19 | alpine:3.19 | **~7 MB** | | | |
| Rocky 9 minimal | rockylinux:9-minimal | ~115 MB | | | |
| Kali Rolling | kalilinux/kali-rolling | ~130 MB | | | |

---

## 9. Criterio 7 — Red Básica

**Puntaje:** 0.5 pt | **Evidencia:** ping exitoso, curl exitoso

### Verificar conectividad entre Pods

```bash
# Obtener IP del Pod ubuntu
UBUNTU_IP=$(kubectl get pod ubuntu -n os-lab -o jsonpath='{.status.podIP}')
echo "IP de ubuntu: $UBUNTU_IP"

# Desde debian, hacer ping a ubuntu
kubectl exec debian -n os-lab -- ping -c 3 $UBUNTU_IP
```

### Verificar conectividad a internet

```bash
# Ping a DNS público
kubectl exec ubuntu -n os-lab -- ping -c 3 8.8.8.8

# curl a sitio externo
kubectl exec ubuntu -n os-lab -- curl -I https://example.com

# En Alpine (curl puede no estar, usar wget)
kubectl exec alpine -n os-lab -- wget -qO- https://example.com | head -5
```

### Instalar herramientas de red si faltan

```bash
# En Alpine
kubectl exec -it alpine -n os-lab -- sh
apk add curl iputils
ping -c 2 8.8.8.8
exit
```

### Ver interfaces de red

```bash
kubectl exec ubuntu -n os-lab -- ip addr show
kubectl exec ubuntu -n os-lab -- ip route show
```

---

## 10. Criterio 8 — Script de Verificación Automática

**Puntaje:** 0.5 pt | **Evidencia:** salida de ./verify_lab.sh con ✅

```bash
# Desde el directorio del proyecto
make verify

# O directamente
chmod +x scripts/verify_lab.sh
bash scripts/verify_lab.sh
```

**Salida esperada (fragmento):**
```
══════════════════════════════════════════════════
  CRITERIO 1 — Despliegue del Clúster y Pods
══════════════════════════════════════════════════

  ✅ PASS  Clúster kind 'os-lab' activo
  ✅ PASS  Namespace 'os-lab' existe
  ✅ PASS  Pod 'ubuntu' → Running/Ready
  ✅ PASS  Pod 'debian' → Running/Ready
  ✅ PASS  Pod 'alpine' → Running/Ready
  ✅ PASS  Pod 'centos' → Running/Ready
  ✅ PASS  Pod 'kali' → Running/Ready
```

---

## 11. Criterio 9 — Limpieza del Laboratorio

**Puntaje:** 0.5 pt | **Evidencia:** Pods eliminados, clúster destruido

```bash
# Paso 1: Eliminar Pods y namespace
make clean

# Verificar que el namespace fue eliminado
kubectl get namespace os-lab   # debe dar "Error: namespaces not found"

# Paso 2: Destruir el clúster kind
make cluster-down

# Verificar que el clúster fue eliminado
kind get clusters   # debe estar vacío o sin 'os-lab'
```

**Salida esperada:**
```
▶  Eliminando recursos en namespace 'os-lab'...
pod "ubuntu" deleted
pod "debian" deleted
pod "alpine" deleted
pod "centos" deleted
pod "kali" deleted
namespace "os-lab" deleted
✅  Namespace y Pods eliminados.

▶  Eliminando clúster kind 'os-lab'...
Deleting cluster "os-lab" ...
✅  Clúster eliminado.
```

---

## 12. Criterio 10 — Reflexión Comparativa

**Puntaje:** 0.5 pt | **Evidencia:** análisis escrito (mínimo 200 palabras)

Escribe un análisis en tu informe respondiendo:

### Preguntas guía

1. **Alpine vs Ubuntu/Debian:** ¿Por qué Alpine es ~10× más pequeña? ¿Cuándo usarías cada una en producción?

2. **Rocky/CentOS vs Debian-family:** ¿Qué diferencias encontraste en el ecosistema de paquetes (rpm vs deb)? ¿Qué implicaciones tiene para el software empresarial?

3. **Kali Linux:** ¿Qué la hace "especializada"? ¿Es apropiada como sistema operativo de servidor general? ¿Por qué o por qué no?

4. **Contenedores vs VMs:** ¿Por qué todos los Pods tienen el mismo kernel? ¿Qué ganamos y qué perdemos respecto a las VMs en términos de aislamiento?

5. **PID 1 y systemd:** ¿Qué es systemd y por qué no existe en los contenedores? ¿Cómo se gestionan los servicios en su ausencia?

### Plantilla de tabla comparativa

| Característica | Alpine | Ubuntu | Debian | Rocky/CentOS | Kali |
|---------------|--------|--------|--------|-------------|------|
| Familia | musl/BusyBox | Debian | Debian | RHEL | Debian |
| Gestor pkgs | apk | apt-get | apt-get | dnf | apt-get |
| Tamaño imagen | ~7 MB | ~77 MB | ~75 MB | ~115 MB | ~130 MB |
| Uso típico | Contenedores, IoT | Servidores, cloud | Servidores estables | Empresarial, RHEL | Pentesting, seguridad |
| Ventaja clave | Mínima superficie de ataque | Amplio ecosistema | Estabilidad extrema | Compatibilidad RHEL | Herramientas de seguridad |
| Desventaja | Librerías limitadas (musl) | Imagen pesada | Ciclos lentos | Más pesada | No para producción general |
| PID 1 (contenedor) | sh | sh | sh | sh | sh |

---

## 13. Tabla de Evidencias

Completa esta tabla para tu informe de laboratorio:

| # | Criterio | Comando ejecutado | Captura | Puntaje |
|---|----------|------------------|---------|---------|
| 1 | Clúster + Pods Running | `make all` / `kubectl get pods -n os-lab` | ⬜ | /1.0 |
| 2 | Identificación SO (3 Pods) | `cat /etc/os-release && uname -a` | ⬜ | /0.5 |
| 3 | Instalación paquete + tabla | `apt-get/apk/dnf install vim` | ⬜ | /1.0 |
| 4 | PID 1 + ps aux + top | `ps -p 1` / `ps aux` / `top` | ⬜ | /0.5 |
| 5 | Usuario estudiante | `grep estudiante /etc/passwd` | ⬜ | /0.5 |
| 6 | /bin vs /usr/bin + du -sh | `ls /bin \| wc -l` / `du -sh /` | ⬜ | /0.5 |
| 7 | ping + curl | `ping -c 3 8.8.8.8` / `curl -I ...` | ⬜ | /0.5 |
| 8 | verify_lab.sh | `make verify` | ⬜ | /0.5 |
| 9 | Limpieza | `make clean && make cluster-down` | ⬜ | /0.5 |
| 10 | Reflexión escrita | Análisis en informe | ⬜ | /0.5 |
| | | | **TOTAL** | **/6.0** |

---

## 🆘 Solución de Problemas Frecuentes

### Pod en estado `ErrImagePull` o `ImagePullBackOff`

```bash
# Ver detalles del error
kubectl describe pod kali -n os-lab

# Causa: límite de rate de Docker Hub (sin autenticarse: 100 pulls/6h)
# Solución: autenticarse en Docker Hub
docker login
# Luego re-crear el Pod
kubectl delete pod kali -n os-lab
kubectl apply -f k8s/pods/kali-pod.yaml -n os-lab
```

### Pod en `CrashLoopBackOff`

```bash
# Ver logs del contenedor
kubectl logs ubuntu -n os-lab
kubectl logs ubuntu -n os-lab --previous   # si ya reinició
kubectl describe pod ubuntu -n os-lab
```

### `kind create cluster` falla

```bash
# Verificar que Docker esté corriendo
docker info

# Verificar espacio en disco (kind requiere ~2 GB libre)
df -h

# Si hay un clúster viejo con el mismo nombre
kind delete cluster --name os-lab
```

### `kubectl get pods` — "connection refused"

```bash
# El contexto kubectl puede no estar apuntando al clúster kind
kubectl config get-contexts
kubectl config use-context kind-os-lab
```

---

*Laboratorio desarrollado para el curso de Sistemas Operativos — UAJS 2025-II*  
*Basado en: Kubernetes, kind, y distribuciones Linux de referencia*
