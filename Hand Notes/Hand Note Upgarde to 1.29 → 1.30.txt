Previously we build our K8S Home Lab, Today we are going to upgrade our k8S Version
You can find our K8S Lab here: https://github.com/farhanahad016/kubernetes-kubeadm-proxmox-lab

To see current version of k8s
# kubectl get nodes

As like normal package upgrade, you can't just upgrade k8s to its latest version.
you have to go through all the sequential versions one by one & step by step. 

For example, now our Home Lab cluster
# kubectl get nodes -> 1.29.15
# Kubeadm version - > Major:"1", Minor:"29"

what we have to do is, 

-> 1.29 → 1.30 -> 1.31 -> 1.32 -> 1.33 -> 1.34 -> 1.35 -> 1.36 -> 1.37

Step by Step: (Do it accordingly, don't skip any part)

1st Update ControlPLane
2nd Update Nodes

For each update every time:
1st Update -> ** Kubeadm (Responsible for Cluster lifecycle & config)
2nd Update -> ** Kubelet (Responsible for Node Agent)
3rd Update -> ** Kubectl (Responsible for Cli)
(NOTE: Don't update kubelet or kubectl before completely updating kubeadm, Otherwise it will create unnecessary headaches)

Simple Sequence:
1. For Control Plane: Kubeadm -> Kubeadm upgrade apply -> kubelet
2. For Worker Node: Drain -> Kubeadm -> Kubeadm upgrade node -> Kubelet -> Uncordon

For verify
# kubectl get nodes
# Kubeadm version

..........................................................................................................
( FOR 1.29 → 1.30 ) 
### ON Control Plane ###
1. Configure K8S Repo:
# sudo apt-get update
# sudo mkdir -p /etc/apt/keyrings
# curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.30/deb/Release.key | sudo gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
# echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.30/deb/ /" | sudo tee /etc/apt/sources.list.d/kubernetes.list
# sudo apt-get update

2. Unhold & Update Kubeadm
# sudo apt-mark unhold kubeadm kubelet kubectl
( Check available version first)
# sudo apt-cache madison kubeadm
# sudo apt-get install -y kubeadm=1.30.14-1.1
# kubeadm version
( Check available version first)
# sudo kubeadm upgrade plan
# sudo kubeadm upgrade apply v1.30.14

3. Update kubelet & kubectl
( Check available version first)
# sudo apt-cache madison kubeadm
# sudo apt-get install -y kubelet=1.30.14-1.1 kubectl=1.30.14-1.1
# sudo systemctl daemon-reload
# sudo systemctl restart kubelet

4. See Results
# kubectl get nodes
Expected output:
Control plane → <<OUR TARGER VERSION>>>
Worker still → <<OUR OLD VERSION>>>

## ON WORKER NODE ###
1. Drain all the worker nodes ( RUN FROM CONTROL PLANE )
# kubectl drain <<WORKER NODE NAME>> --ignore-daemonsets --force 

2. Configure K8S Repo: ( RUN FROM Worker Node)
( NOW SSH INTO <<WORKER NODE NAME>> & RUN FOLLOWING COMMANDS)
# sudo mkdir -p /etc/apt/keyrings
# curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.30/deb/Release.key | sudo gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
# echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.30/deb/ /" | sudo tee /etc/apt/sources.list.d/kubernetes.list
# sudo apt-get update

3. Unhold & Update Kubeadm ( RUN FROM Worker Node)
# sudo apt-mark unhold kubeadm kubelet kubectl
( Check available version first)
# sudo apt-cache madison kubeadm
# sudo apt-get install -y kubeadm=1.30.14-1.1
# kubeadm version

3. Update Worker Node Data on Control Plane ( RUN FROM CONTROL PLANE )
# sudo kubeadm upgrade node

4. Update kubelet & kubectl ( RUN FROM Worker Node)
( NOW SSH INTO <<WORKER NODE NAME>> & RUN FOLLOWING COMMANDS)
( Check available version first)
# sudo apt-cache madison kubeadm
# sudo apt-get install -y kubelet=1.30.14-1.1 kubectl=1.30.14-1.1
# sudo systemctl daemon-reload
# sudo systemctl restart kubelet
# kubelet --version

5. Again Update Worker Node Data on Control Plane ( RUN FROM CONTROL PLANE )
# kubectl uncordon <<WORKER NODE NAME>>
# kubectl get nodes
Expected output:
Control plane → <<OUR TARGER VERSION>>>
Worker still → <<OUR TARGER VERSION>>>

................................................................................................................

DO THE REPEAT OPERATION FOR -> 1.29 → 1.30 -> 1.31 -> 1.32 -> 1.33 -> 1.34 -> 1.35 -> 1.36 -> 1.37

