# Run a Docker container interactively with all host GPUs attached
function dockergpu --wraps='docker run -it --gpus all' --description 'alias dockergpu=docker run -it --gpus all'
    docker run -it --gpus all $argv
end
