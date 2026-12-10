PREFIX gdb:   <http://www.ontotext.com/graphdb/>
PREFIX graph: <http://www.ontotext.com/graphdb/graph/>
PREFIX acct:  <http://www.ontotext.com/graphdb/data/account/>
PREFIX role:  <http://www.ontotext.com/graphdb/data/role/>
PREFIX repo:  <http://www.ontotext.com/graphdb/data/repository/>

{{- $accessModes := dict "READ" "read" "WRITE" "write" "MAINTAIN" "maintain" }}
{{- $customRoles := dict }}
{{- $repositories := dict }}
{{- $accountPermissions := dict }}

graph:accounts {
  {{- range $name, $user := . }}
    {{- $roles := dict }}
    {{- $permissions := dict }}
    {{- range $user.grantedAuthorities }}
      {{- $parts := splitn "_REPO_" 2 . }}
      {{- $mode := get $accessModes $parts._0 }}
      {{- if and $mode (eq (len $parts) 2) }}
        {{- $repo := $parts._1 }}
        {{- $graphql := and (ne $mode "maintain") (hasSuffix ":GRAPHQL" $repo) }}
        {{- if $graphql }}
          {{- $repo = trimSuffix ":GRAPHQL" $repo }}
        {{- end }}
        {{- $predicate := printf "%sAccess" $mode }}
        {{- $object := printf "repo:%s" $repo }}
        {{- if and (ne $mode "maintain") (hasPrefix "*" $repo) }}
          {{- $predicate = printf "%sPattern" $predicate }}
          {{- $object = `"*"` }}
        {{- else }}
          {{- $_ := set $repositories $repo true }}
        {{- end }}
        {{- /* Preserve the original output of both access predicates for GraphQL grants. */}}
        {{- $predicates := list $predicate }}
        {{- if $graphql }}
          {{- $predicates = list $predicate (printf "graphql%s" (title $predicate)) }}
        {{- end }}
        {{- range $predicates }}
          {{- if not (hasKey $permissions .) }}
            {{- $_ := set $permissions . (dict) }}
          {{- end }}
          {{- $_ := set (get $permissions .) $object true }}
        {{- end }}
      {{- else if hasPrefix "CUSTOM_" . }}
        {{- $role := trimPrefix "CUSTOM_" . }}
        {{- $_ := set $customRoles $role true }}
        {{- $_ := set $roles (printf "role:%s" $role) true }}
      {{- else }}
        {{- $_ := set $roles (printf "gdb:%s" (camelcase (lower .))) true }}
      {{- end }}
    {{- end }}
    {{- if $permissions }}
      {{- $_ := set $accountPermissions $name $permissions }}
    {{- end }}
  acct:{{ $name }}
    a gdb:Account ;
    gdb:username {{ $user.username | toString | toJson }} ;
    gdb:identityProvider gdb:IdentityProviderLocal ;
    gdb:passwordHash {{ $user.password | toString | toJson }}
    {{- if $roles }} ;
    gdb:hasRole {{ keys $roles | sortAlpha | join ", " }}
    {{- end }} .
  {{- end }}

  {{- range $role, $_ := $customRoles }}
  role:{{ $role }}
    a gdb:CustomRole ;
    gdb:roleName {{ $role | toJson }} .
  {{- end }}
}

graph:permissions {
  {{- range $name, $permissions := $accountPermissions }}
    {{- range $predicate, $objects := $permissions }}
  acct:{{ $name }} gdb:{{ $predicate }} {{ keys $objects | sortAlpha | join ", " }} .
    {{- end }}
  {{- end }}
}
{{- if $repositories }}

graph:repositories {
  {{- range $repo, $_ := $repositories }}
  repo:{{ $repo }}
    a gdb:Repository ;
    gdb:repositoryId {{ $repo | toJson }} .
  {{- end }}
}
{{- end }}
