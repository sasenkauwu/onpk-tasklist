{{/* Meno vsetkych objektov chartu. Zhoduje sa s menom releasu, napr. tasklist-frontend. */}}
{{- define "frontend.fullname" -}}
{{- default .Release.Name .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/* Nemenne labely, podla ktorych Service a Deployment hladaju svoje pody. */}}
{{- define "frontend.selectorLabels" -}}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/* Vsetky odporucane Kubernetes labely. */}}
{{- define "frontend.labels" -}}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | trunc 63 | trimSuffix "-" }}
{{ include "frontend.selectorLabels" . }}
app.kubernetes.io/version: {{ .Values.image.tag | trunc 63 | quote }}
app.kubernetes.io/component: web
app.kubernetes.io/part-of: tasklist
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}
