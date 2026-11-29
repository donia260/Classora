

pipeline {
    agent any

    options {
        timestamps()
    }

    environment {
        DOCKER_IMAGE = 'classora'
    }

    stages {

        stage('PR Validation') {
            when {
                changeRequest target: 'dev'
            }
            steps {
                echo 'Pull Request targeting dev detected!'
                echo "PR Number: ${env.CHANGE_ID}"
                echo "Source Branch: ${env.CHANGE_BRANCH}"
                echo "Target Branch: ${env.CHANGE_TARGET}"
            }
        }

        stage('Checkout') {
            steps {
                echo 'Checking out Classora source code...'
                checkout scm
            }
        }

        stage('Setup') {
            steps {
                echo 'Installing dependencies...'
                bat 'npm.cmd ci --fetch-retries=5 --fetch-retry-mintimeout=20000 --fetch-retry-maxtimeout=120000 --fetch-timeout=300000'
            }
        }

        stage('Build') {
            steps {
                echo 'Building Classora application...'
                bat 'npm.cmd run build'
            }
        }

        stage('Parallel Node Builds') {
            when {
                branch 'dev'
            }
            parallel {
                stage('Node.js 20') {
                    steps {
                        bat '''
                            docker run --rm ^
                            -v "%WORKSPACE%:/app" ^
                            -w /app ^
                            node:20-alpine sh -c "npm ci && npm run build"
                        '''
                    }
                }

                stage('Node.js 22') {
                    steps {
                        bat '''
                            docker run --rm ^
                            -v "%WORKSPACE%:/app" ^
                            -w /app ^
                            node:22-alpine sh -c "npm ci && npm run build"
                        '''
                    }
                }
            }
        }

        stage('Docker Build') {
            steps {
                withCredentials([
                    string(credentialsId: 'supabase-url', variable: 'SUPABASE_URL'),
                    string(credentialsId: 'supabase-anon-key', variable: 'SUPABASE_ANON_KEY')
                ]) {
                    bat '''
                        docker build ^
                        --build-arg VITE_SUPABASE_URL=%SUPABASE_URL% ^
                        --build-arg VITE_SUPABASE_ANON_KEY=%SUPABASE_ANON_KEY% ^
                        -t classora:%BUILD_NUMBER% .
                    '''
                }
            }
        }

        stage('Docker Run') {
            steps {
                bat '''
                    docker run -d -P --name classora-ci-%BUILD_NUMBER% classora:%BUILD_NUMBER%
                '''
            }
        }

        stage('Tag Detection') {
            when {
                buildingTag()
            }
            steps {
                echo "Version tag detected: ${env.TAG_NAME}"
            }
        }
    }

    post {
        always {
            bat 'docker rm -f classora-ci-%BUILD_NUMBER% 2>NUL || exit /b 0'
        }
    }
}

