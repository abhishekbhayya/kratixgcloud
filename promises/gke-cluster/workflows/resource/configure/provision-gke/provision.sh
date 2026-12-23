
#!/bin/sh
set -eu

echo "Starting GKE cluster provisioning..."

REQUEST="/kratix/input/object.yaml"

if [ ! -f "$REQUEST" ]; then
  echo "ERROR: Request file not found: $REQUEST"
  exit 1
fi

: "${GCP_PROJECT_ID:?ERROR: GCP_PROJECT_ID environment variable is not set}"

NAMESPACE=$(yq -r '.metadata.namespace' "$REQUEST")
RESOURCE_NAME=$(yq -r '.metadata.name' "$REQUEST")

CLUSTER_TYPE=$(yq -r '.spec.clusterType // "zonal"' "$REQUEST")
REGION=$(yq -r '.spec.region // "asia-south1"' "$REQUEST")
ZONE=$(yq -r '.spec.zone // "asia-south1-a"' "$REQUEST")
MACHINE_TYPE=$(yq -r '.spec.machineType // "e2-standard-2"' "$REQUEST")
NODE_COUNT=$(yq -r '.spec.nodeCount // 1' "$REQUEST")

PROJECT_ID="$GCP_PROJECT_ID"
CLUSTER_NAME="${NAMESPACE}-${RESOURCE_NAME}"

if [ "$CLUSTER_TYPE" != "zonal" ] && [ "$CLUSTER_TYPE" != "regional" ]; then
  echo "ERROR: clusterType must be zonal or regional. Received: $CLUSTER_TYPE"
  exit 1
fi

if [ "${#CLUSTER_NAME}" -gt 24 ]; then
  echo "ERROR: Generated cluster name exceeds 24 characters: $CLUSTER_NAME"
  echo "Namespace: $NAMESPACE"
  echo "Resource name: $RESOURCE_NAME"
  echo "Maximum allowed resource name length: $((24 - ${#NAMESPACE} - 1))"
  exit 1
fi

echo "Request details:"
echo "  Namespace:    $NAMESPACE"
echo "  Resource:     $RESOURCE_NAME"
echo "  Cluster name: $CLUSTER_NAME"
echo "  Cluster type: $CLUSTER_TYPE"
echo "  Region:       $REGION"
echo "  Zone:         $ZONE"
echo "  Machine type: $MACHINE_TYPE"
echo "  Node count:   $NODE_COUNT"

cd /workspace/terraform

cat > terraform.tfvars <<EOF
project_id   = "$PROJECT_ID"
cluster_name = "$CLUSTER_NAME"
cluster_type = "$CLUSTER_TYPE"
region       = "$REGION"
zone         = "$ZONE"
machine_type = "$MACHINE_TYPE"
node_count   = $NODE_COUNT
EOF

STATE_PREFIX="kratix/gke-clusters/${NAMESPACE}/${RESOURCE_NAME}"

terraform init -reconfigure \
  -backend-config="bucket=project-2ad285f5-2828-46ef-9de-kratix-tfstate" \
  -backend-config="prefix=${STATE_PREFIX}"

terraform plan
terraform apply -auto-approve

echo "GKE cluster provisioning completed successfully!"
