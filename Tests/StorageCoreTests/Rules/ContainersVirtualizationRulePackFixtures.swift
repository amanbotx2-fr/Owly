@testable import StorageCore

enum ContainersVirtualizationRulePackFixtures {
    struct ApplicationFixture {
        let application: String
        let path: String
        let ruleID: String
        let recommendation: IntelligenceRecommendation.Kind
    }

    struct ClassificationFixture {
        let path: String
        let ruleID: String
        let riskLevel: RiskLevel
        let safeToDelete: Bool
        let recommendation: IntelligenceRecommendation.Kind
    }

    struct PrecedenceFixture {
        let path: String
        let winningRuleID: String
        let discardedRuleIDs: Set<String>
    }

    static let applicationFixtures = [
        ApplicationFixture(
            application: "Docker Desktop",
            path:
                "~/Library/Containers/com.docker.docker/Data/vms/0/data/Docker.raw",
            ruleID: "docker-desktop-virtual-disk",
            recommendation: .review
        ),
        ApplicationFixture(
            application: "Docker Engine",
            path: "/var/lib/docker/volumes/database/_data/store.db",
            ruleID: "docker-engine-storage",
            recommendation: .review
        ),
        ApplicationFixture(
            application: "Podman",
            path: "~/.cache/containers/short-name-aliases.conf",
            ruleID: "podman-short-name-cache",
            recommendation: .safeToClean
        ),
        ApplicationFixture(
            application: "Colima",
            path: "~/Library/Caches/colima/caches/base-image.raw",
            ruleID: "colima-cache",
            recommendation: .safeToClean
        ),
        ApplicationFixture(
            application: "Lima",
            path: "~/Library/Caches/lima/download/by-url-sha256/image/data",
            ruleID: "lima-cache",
            recommendation: .safeToClean
        ),
        ApplicationFixture(
            application: "Rancher Desktop",
            path: "~/Library/Caches/rancher-desktop/k3s/image.tar.zst",
            ruleID: "rancher-desktop-cache",
            recommendation: .safeToClean
        ),
        ApplicationFixture(
            application: "OrbStack",
            path:
                "~/Library/Group Containers/HUAQ24HBR6.dev.orbstack/data/data.img",
            ruleID: "orbstack-storage",
            recommendation: .review
        ),
        ApplicationFixture(
            application: "Multipass",
            path:
                "/var/root/Library/Caches/multipassd/network-cache/image.json",
            ruleID: "multipass-cache",
            recommendation: .safeToClean
        ),
        ApplicationFixture(
            application: "UTM",
            path:
                "~/Library/Containers/com.utmapp.UTM/Data/Documents/Linux.utm/Images/disk.qcow2",
            ruleID: "utm-virtual-machines",
            recommendation: .review
        ),
        ApplicationFixture(
            application: "VMware Fusion",
            path:
                "~/Documents/Virtual Machines.localized/Linux.vmwarevm/disk.vmdk",
            ruleID: "vmware-fusion-virtual-machines",
            recommendation: .review
        ),
        ApplicationFixture(
            application: "Parallels Desktop",
            path: "~/Parallels/Windows 11.pvm/harddisk.hdd",
            ruleID: "parallels-virtual-machines",
            recommendation: .review
        ),
    ]

    static let classificationFixtures = [
        ClassificationFixture(
            path: "/var/lib/buildkit/cache.db",
            ruleID: "docker-buildkit-cache",
            riskLevel: .safe,
            safeToDelete: true,
            recommendation: .safeToClean
        ),
        ClassificationFixture(
            path:
                "~/Library/Containers/com.docker.docker/Data/log/vm/init.log",
            ruleID: "docker-desktop-logs",
            riskLevel: .safe,
            safeToDelete: true,
            recommendation: .safeToClean
        ),
        ClassificationFixture(
            path: "~/.colima/_lima/colima/ha.stderr.log",
            ruleID: "colima-logs",
            riskLevel: .safe,
            safeToDelete: true,
            recommendation: .safeToClean
        ),
        ClassificationFixture(
            path: "~/.lima/default/serial.log",
            ruleID: "lima-logs",
            riskLevel: .safe,
            safeToDelete: true,
            recommendation: .safeToClean
        ),
        ClassificationFixture(
            path:
                "~/Library/Application Support/rancher-desktop/lima/0/ha.stderr.log",
            ruleID: "rancher-desktop-logs",
            riskLevel: .safe,
            safeToDelete: true,
            recommendation: .safeToClean
        ),
        ClassificationFixture(
            path:
                "~/.local/share/containers/podman/machine/applehv/podman-machine-default.raw",
            ruleID: "podman-machine-images",
            riskLevel: .review,
            safeToDelete: false,
            recommendation: .review
        ),
        ClassificationFixture(
            path:
                "/var/root/Library/Application Support/multipassd/qemu/vault/instances/primary/disk.qcow2",
            ruleID: "multipass-instances",
            riskLevel: .review,
            safeToDelete: false,
            recommendation: .review
        ),
        ClassificationFixture(
            path: "~/.docker/config.json",
            ruleID: "docker-desktop-configuration",
            riskLevel: .critical,
            safeToDelete: false,
            recommendation: .keep
        ),
        ClassificationFixture(
            path: "~/.config/containers/auth.json",
            ruleID: "podman-configuration",
            riskLevel: .critical,
            safeToDelete: false,
            recommendation: .keep
        ),
    ]

    static let precedenceFixtures = [
        PrecedenceFixture(
            path:
                "~/Library/Containers/com.docker.docker/Data/log/vm/init.log",
            winningRuleID: "docker-desktop-logs",
            discardedRuleIDs: ["docker-desktop-configuration"]
        ),
        PrecedenceFixture(
            path:
                "~/Library/Containers/com.docker.docker/Data/vms/0/data/Docker.raw",
            winningRuleID: "docker-desktop-virtual-disk",
            discardedRuleIDs: ["docker-desktop-configuration"]
        ),
        PrecedenceFixture(
            path: "~/.colima/_lima/colima/ha.stderr.log",
            winningRuleID: "colima-logs",
            discardedRuleIDs: ["colima-default-vm"]
        ),
        PrecedenceFixture(
            path: "~/.lima/default/lima.yaml",
            winningRuleID: "lima-configuration",
            discardedRuleIDs: ["lima-default-instance"]
        ),
        PrecedenceFixture(
            path:
                "/var/root/Library/Application Support/multipassd/qemu/vault/instances/primary/disk.qcow2",
            winningRuleID: "multipass-instances",
            discardedRuleIDs: ["multipass-configuration"]
        ),
        PrecedenceFixture(
            path:
                "~/Library/Group Containers/HUAQ24HBR6.dev.orbstack/data/data.img",
            winningRuleID: "orbstack-storage",
            discardedRuleIDs: ["orbstack-configuration"]
        ),
        PrecedenceFixture(
            path:
                "~/Library/Application Support/rancher-desktop/lima/0/ha.stderr.log",
            winningRuleID: "rancher-desktop-logs",
            discardedRuleIDs: [
                "rancher-desktop-configuration",
                "rancher-desktop-vm-data",
            ]
        ),
        PrecedenceFixture(
            path:
                "~/Library/Containers/com.utmapp.UTM/Data/Documents/Linux.utm/Images/disk.qcow2",
            winningRuleID: "utm-virtual-machines",
            discardedRuleIDs: ["utm-configuration"]
        ),
        PrecedenceFixture(
            path:
                "~/Library/Group Containers/4C6364ACXT.com.parallels.desktop.appstore/"
                + "Shared/Parallels/Linux.pvm/disk.hdd",
            winningRuleID: "parallels-virtual-machines",
            discardedRuleIDs: ["parallels-configuration"]
        ),
    ]

    static let protectedPaths = [
        "~/.docker/config.json",
        "/Library/Application Support/com.docker.docker/admin-settings.json",
        "~/.config/containers/auth.json",
        "~/.colima/default/colima.yaml",
        "~/.lima/_config/user",
        "~/Library/Application Support/rancher-desktop/rd-engine.json",
        "~/.orbstack/ssh/id_ed25519",
        "/var/root/Library/Application Support/multipassd/authenticated-certs/client.pem",
        "~/Library/Containers/com.utmapp.UTM/Data/Library/Preferences/com.utmapp.UTM.plist",
        "/Library/Preferences/VMware Fusion/networking",
        "~/Library/Preferences/com.parallels.Parallels Desktop.plist",
    ]

    static let persistentStoragePaths = [
        "~/Library/Containers/com.docker.docker/Data/vms/0/data/Docker.raw",
        "/var/lib/docker/volumes/database/_data/store.db",
        "~/.local/share/containers/storage/volumes/database/_data/store.db",
        "~/.colima/_lima/colima/diffdisk",
        "~/.lima/default/diffdisk",
        "~/Library/Application Support/rancher-desktop/lima/0/diffdisk",
        "~/Library/Group Containers/HUAQ24HBR6.dev.orbstack/data/data.img",
        "/var/root/Library/Application Support/multipassd/qemu/vault/instances/primary/disk.qcow2",
        "~/Library/Containers/com.utmapp.UTM/Data/Documents/Linux.utm/Images/disk.qcow2",
        "~/Documents/Virtual Machines/Linux.vmwarevm/disk.vmdk",
        "~/Parallels/Windows.pvm/harddisk.hdd",
    ]

}

extension ContainersVirtualizationRulePackFixtures {
    static let unknownPaths = [
        "~/Projects/App/docker-compose.yml",
        "~/Projects/App/.devcontainer/devcontainer.json",
        "~/Virtual Machines/production.qcow2",
        "~/ExternalVMs/database.raw",
        "~/.lima/custom-production/diffdisk",
    ]
}
