provider "openstack" {
  insecure = true
  # auth_url, user_name, password, tenant_name, user_domain_name, project_domain_name
  # are read from OS_AUTH_URL / OS_USERNAME / OS_PASSWORD / OS_PROJECT_NAME /
  # OS_USER_DOMAIN_NAME / OS_PROJECT_DOMAIN_NAME — populated by `source ../setup-env.sh`.
}
