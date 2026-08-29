{{/*
Expand the name of the chart.
*/}}
{{- define "cloudops.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "cloudops.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Common Helm and Kubernetes Labels
*/}}
{{- define "cloudops.labels" -}}
helm.sh/chart: {{ include "cloudops.name" . }}-{{ .Chart.Version | replace "+" "_" }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/part-of: {{ .Values.global.projectName | default "cloudops" }}
environment: {{ .Values.global.environment | default "development" }}
{{- end }}

{{/*
Backend Selector labels
*/}}
{{- define "cloudops.backend.selectorLabels" -}}
app.kubernetes.io/name: {{ include "cloudops.name" . }}-backend
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/component: api
{{- end }}

{{/*
Frontend Selector labels
*/}}
{{- define "cloudops.frontend.selectorLabels" -}}
app.kubernetes.io/name: {{ include "cloudops.name" . }}-frontend
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/component: ui
{{- end }}
