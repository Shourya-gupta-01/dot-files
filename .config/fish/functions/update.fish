# Extract <file.tar.gz> into a matching directory in the CWD, then remove the archive.
function update --description 'Update a folder from a .tar.gz extension archive'
    if test (count $argv) -ne 1; or not test -f "$argv[1]"
        echo "Usage: update <file.tar.gz>"
        return 1
    end

    set -l filePath (basename "$argv[1]" .tar.gz)
    if not test -d "$filePath"
        echo "Target directory '$filePath' does not exist."
        echo "Creating one:"
        mkdir -p "$filePath"
    end

    tar -xzf "$argv[1]" -C "$filePath"; and rm -f -- "$argv[1]"
end
