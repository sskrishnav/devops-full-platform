{{/* What the app's container and its jobs' containers share. */}}
{{- define "service.container" -}}
image: "{{ .Values.image.repository | default (printf "%s/%s" .Values.image.registry .Release.Name) }}:{{ required "image.tag is missing: set it in gitops/workloads/<app>/<env>.yaml" .Values.image.tag }}"
env:
  {{- range $name, $value := .Values.env }}
  - name: {{ $name }}
    value: {{ $value | quote }}
  {{- end }}
  {{- if .Values.database.enabled }}
  - name: DB_HOST
    valueFrom:
      configMapKeyRef:
        name: {{ .Release.Name }}-db
        key: DB_HOST # ACK writes it once the database is up (database.yaml)
  {{- range $name := list "DB_PORT" "DB_NAME" "DB_USER" }}
  - name: {{ $name }}
    valueFrom:
      configMapKeyRef:
        name: {{ $.Release.Name }}-db
        key: {{ $name }}
  {{- end }}
  - name: DB_PASSWORD
    valueFrom:
      secretKeyRef:
        name: {{ .Release.Name }}-db
        key: password
  {{- end }}
securityContext:
  allowPrivilegeEscalation: false
  readOnlyRootFilesystem: true
  capabilities:
    drop: [ALL]
resources:
  {{- toYaml .Values.resources | nindent 2 }}
volumeMounts:
  - name: tmp
    mountPath: /tmp # the root filesystem is read-only
{{- end }}

{{/* What the app's pods and its jobs' pods share. */}}
{{- define "service.pod" -}}
automountServiceAccountToken: false # apps don't talk to Kubernetes
securityContext:
  runAsNonRoot: true
  runAsUser: 10001
  runAsGroup: 10001
  seccompProfile:
    type: RuntimeDefault
volumes:
  - name: tmp
    emptyDir: {}
{{- end }}
