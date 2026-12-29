FROM swr.cn-south-1.myhuaweicloud.com/ascendhub/mindie-motor:3.3.0b2-vllm_ascend0.34.0rc1-a2-ubuntu22.04-py3.12
COPY motor-*.whl /tmp/
RUN pip install --no-deps --force-reinstall /tmp/motor-*.whl && rm -f /tmp/motor-*.whl
