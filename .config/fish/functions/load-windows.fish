# Mount an NTFS Windows partition (5 -> C:, 6 -> D:, 7 -> E:) under /mnt/
function load-windows --description 'Load Windows Drive in mnt/'
    set -l drive_letter ""
    switch "$argv[1]"
        case 5
            set drive_letter C
        case 6
            set drive_letter D
        case 7
            set drive_letter E
        case '*'
            echo "Enter Valid Partition Number"
            return 0
    end

    echo "Mounting Drive $drive_letter:"
    sudo mount -t ntfs-3g /dev/nvme0n1p$argv[1] /mnt/windows$drive_letter/
end
