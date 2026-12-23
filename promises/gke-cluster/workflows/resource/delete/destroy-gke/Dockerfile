
FROM alpine:3.21

# Install required utilities
RUN apk add --no-cache bash curl unzip ca-certificates

# Install Terraform
ARG TERRAFORM_VERSION=1.16.2

RUN curl -fsSLo /tmp/terraform.zip \
    "https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}/terraform_${TERRAFORM_VERSION}_linux_amd64.zip" \
    && unzip /tmp/terraform.zip -d /usr/local/bin \
    && rm /tmp/terraform.zip

# Install yq
ARG YQ_VERSION=v4.45.1

RUN curl -fsSLo /usr/local/bin/yq \
    "https://github.com/mikefarah/yq/releases/download/${YQ_VERSION}/yq_linux_amd64" \
    && chmod +x /usr/local/bin/yq

WORKDIR /workspace

# Copy Terraform module
COPY terraform/gke/ /workspace/terraform/

# Copy deletion script
COPY promises/gke-cluster/workflows/resource/delete/destroy-gke/destroy.sh /usr/local/bin/destroy.sh

RUN sed -i 's/\r$//' /usr/local/bin/destroy.sh \
    && /bin/sh -n /usr/local/bin/destroy.sh \
    && chmod +x /usr/local/bin/destroy.sh

ENTRYPOINT ["/bin/sh", "/usr/local/bin/destroy.sh"]
