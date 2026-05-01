Vagrant.configure("2") do |config|

  NETWORK = "192.168.56"

  config.vm.provider "virtualbox" do |vb|
    vb.gui = false
  end

  config.vm.define "attacker" do |attacker|

    attacker.vm.box = "kalilinux/rolling"
    attacker.vm.hostname = "attacker"

    attacker.vm.network "private_network", ip: "#{NETWORK}.10"

    attacker.vm.provider "virtualbox" do |vb|
      vb.name = "lab7-attacker"
      vb.memory = 4096
      vb.cpus = 2
    end

    attacker.vm.provision "shell",
      path: "scripts/setup_attacker.sh",
      privileged: true
  end

  config.vm.define "ms3_ubuntu" do |ubuntu|

    ubuntu.vm.box = "rapid7/metasploitable3-ub1404"
    ubuntu.vm.hostname = "ms3-ubuntu"

    ubuntu.vm.network "private_network", ip: "#{NETWORK}.20"

    ubuntu.vm.provider "virtualbox" do |vb|
      vb.name = "lab7-ms3-ubuntu"
      vb.memory = 2048
      vb.cpus = 1
    end

  end

  config.vm.define "ms3_windows" do |win|

    win.vm.box = "rapid7/metasploitable3-win2k8"
    win.vm.hostname = "ms3-windows"

    win.vm.network "private_network", ip: "#{NETWORK}.30"

    win.vm.provider "virtualbox" do |vb|
      vb.name = "lab7-ms3-windows"
      vb.memory = 4096
      vb.cpus = 2
    end

  end

end