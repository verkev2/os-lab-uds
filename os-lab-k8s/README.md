# 🐧 OS-Lab en Kubernetes
> Laboratorio de Sistemas Operativos — UAJS | Corporación Universitaria Antonio José de Sucre  
> Docente: Jaider Enrique Reyes Herazo

## ⚡ Inicio rápido

```bash
# 1. Levantar clúster y desplegar todas las distros
make all

# 2. Verificar estado
make status

# 3. Ejecutar rúbrica automática
make verify

# 4. Al finalizar — limpiar todo
make clean && make cluster-down
```

## 📦 Distribuciones incluidas

| Pod | Imagen | Familia | Gestor |
|-----|--------|---------|--------|
| `ubuntu` | ubuntu:22.04 | Debian | apt-get |
| `debian` | debian:12-slim | Debian | apt-get |
| `alpine` | alpine:3.19 | Alpine (musl) | apk |
| `centos` | rockylinux:9-minimal | RHEL | dnf/microdnf |
| `kali` | kalilinux/kali-rolling | Debian-Security | apt-get |

## 🔌 Acceso interactivo a los Pods

```bash
kubectl exec -it ubuntu -n os-lab -- bash
kubectl exec -it debian -n os-lab -- bash
kubectl exec -it alpine -n os-lab -- sh
kubectl exec -it centos -n os-lab -- bash
kubectl exec -it kali   -n os-lab -- bash
```

## 📋 Rúbrica (10 criterios — 6.0 puntos)

| # | Criterio | Pts |
|---|----------|-----|
| 1 | Clúster + Pods Running | 1.0 |
| 2 | Identificación SO (3 Pods) | 0.5 |
| 3 | Gestores de paquetes + tabla | 1.0 |
| 4 | Procesos: ps aux, top, PID 1 | 0.5 |
| 5 | Usuario 'estudiante' creado | 0.5 |
| 6 | /bin vs /usr/bin + du -sh | 0.5 |
| 7 | ping + curl | 0.5 |
| 8 | verify_lab.sh con ✅ | 0.5 |
| 9 | make clean + cluster-down | 0.5 |
| 10 | Reflexión comparativa | 0.5 |
| | **Total** | **6.0** |

## 📚 Guía completa
Ver **[LAB-GUIDE.md](LAB-GUIDE.md)** para instrucciones paso a paso de cada criterio.
