# Kind
kind create cluster --config kind/cluster.yaml

# Consul
kubectl create namespace consul
kubectl create --namespace=consul secret generic consul-ent-license --from-file=\"key=/Users/PATH_TO_LICENSE/consul.hclic\"

helm install --wait consul-namespaces hashicorp/consul --namespace consul --create-namespace  --values namespaces/helm-values-namespaces.yaml --version 2.1.1

export CONSUL_HTTP_TOKEN=$(kubectl get --namespace consul secrets/consul-bootstrap-acl-token --template={{.data.token}} | base64 -d)
export CONSUL_HTTP_ADDR=https://127.0.0.1:8501
export CONSUL_HTTP_SSL_VERIFY=false

# Namespaces
kubectl create namespace ns1
kubectl create namespace ns2

kubectl port-forward svc/consul-ui --namespace consul 8501:443 &                                                                    
consul intention create 'default/*/*' 'default/*/*'
fg
## Ctrl-C now

# DNS
kubectl get svc -n consul consul-dns --output jsonpath='{.spec.clusterIP}'
## output is something like
## 10.96.51.184  
kubectl edit configmap coredns --namespace kube-system

## To add:
: '
consul {
    errors
    cache 30
    forward . 10.96.51.184  
}
 '

kubectl -n kube-system rollout restart deployment coredns

kubectl apply -f namespaces/product-api-db-ns1.yaml
kubectl apply -f namespaces/product-api-ns2.yaml


# Result: Services can't communicate across namespaces
kubectl logs -n ns2 services/product-api -c product-api

# If created in the same NS, the services communicate:
kubectl create namespace test
kubectl apply -f hashicups/namespaces/product-api-db-test.yaml
kubectl apply -f hashicups/namespaces/product-api-test.yaml

kubectl logs -n test services/product-api -c product-api

kubectl port-forward -n test services/product-api 9090:9090 &
http 'localhost:9090/coffees'
fg
## Ctrl-C now

# End
kind delete cluster