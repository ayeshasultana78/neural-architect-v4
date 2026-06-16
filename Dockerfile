# Use the official lightweight Python base image
FROM python:3.11-slim

# Install system dependencies as root (required for apt-get)
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    libgomp1 \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Set up a new user named "user" with UID 1000 (Hugging Face Requirement)
RUN useradd -m -u 1000 user

# Switch to the non-root user early to ensure safe permissions
USER user

# Set environment variables for the non-root user
ENV HOME=/home/user
ENV PATH=/home/user/.local/bin:$PATH

# Set working directory to the user's home app directory
WORKDIR $HOME/app

# Copy requirements manifest with correct ownership
COPY --chown=user requirements.txt .

# Install Python packages locally inside the user's home directory
RUN pip install --no-cache-dir --user -r requirements.txt

# Copy the rest of the application files, ensuring correct ownership
COPY --chown=user . .

# Pre-cache BGE model weights inside the container image during the build phase.
RUN python -c "from sentence_transformers import SentenceTransformer; SentenceTransformer('BAAI/bge-small-en-v1.5')"

# Set environment variables for strict offline execution and CPU optimizations.
# Declared AFTER build-time downloads so they are enforced strictly at container RUNTIME.
ENV HF_HUB_OFFLINE=1
ENV TRANSFORMERS_OFFLINE=1
ENV TOKENIZERS_PARALLELISM=false
ENV OMP_NUM_THREADS=1
ENV MKL_NUM_THREADS=1
ENV OPENBLAS_NUM_THREADS=1
ENV VECLIB_MAXIMUM_THREADS=1
ENV NUMEXPR_NUM_THREADS=1

# Expose port 7860 (Hugging Face specific requirement)
EXPOSE 7860

# Start Streamlit passing CORS and XSRF overrides explicitly (Fixes 403 AxiosError)
CMD ["streamlit", "run", "app.py", "--server.port=7860", "--server.address=0.0.0.0", "--server.maxUploadSize=1024", "--server.enableCORS=false", "--server.enableXsrfProtection=false"]