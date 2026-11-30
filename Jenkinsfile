
pipeline {
    agent any

    options {
        timestamps()
    }

    environment {
        DOCKER_IMAGE = 'classora'
        BASH_EXE = 'C:\\Program Files\\Git\\bin\\bash.exe'
    }

    stages {

        stage('Checkout') {
            steps {
                echo 'Checking out Classora source code...'
                checkout scm
            }
        }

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

        stage('Tag Detection') {
            when {
                buildingTag()
            }
            steps {
                script {
                    if (!(env.TAG_NAME ==~ /^v\d+\.\d+\.\d+$/)) {
                        error("Invalid version tag: ${env.TAG_NAME}. Expected vX.Y.Z")
                    }
                }
                echo "Valid version tag detected: ${env.TAG_NAME}"
            }
        }

        stage('Setup') {
            when {
                anyOf {
                    changeRequest target: 'dev'
                    buildingTag()
                }
            }
            steps {
                echo 'Installing dependencies...'
                bat 'npm.cmd ci --fetch-retries=5 --fetch-retry-mintimeout=20000 --fetch-retry-maxtimeout=120000 --fetch-timeout=300000'
            }
        }

        stage('Build') {
            when {
                anyOf {
                    changeRequest target: 'dev'
                    buildingTag()
                }
            }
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
                            -v "%WORKSPACE%:/src:ro" ^
                            node:20-alpine sh -c "cp -R /src /tmp/classora && cd /tmp/classora && npm ci --fetch-retries=5 --fetch-retry-mintimeout=20000 --fetch-retry-maxtimeout=120000 --fetch-timeout=300000 && npm run build"
                        '''
                    }
                }

                stage('Node.js 22') {
                    steps {
                        bat '''
                            docker run --rm ^
                            -v "%WORKSPACE%:/src:ro" ^
                            node:22-alpine sh -c "cp -R /src /tmp/classora && cd /tmp/classora && npm ci --fetch-retries=5 --fetch-retry-mintimeout=20000 --fetch-retry-maxtimeout=120000 --fetch-timeout=300000 && npm run build"
                        '''
                    }
                }
            }
        }

        stage('Docker Build') {
            when {
                anyOf {
                    changeRequest target: 'dev'
                    branch 'dev'
                    buildingTag()
                }
            }
            steps {
                withCredentials([
                    string(credentialsId: 'supabase-url', variable: 'SUPABASE_URL'),
                    string(credentialsId: 'supabase-anon-key', variable: 'SUPABASE_ANON_KEY')
                ]) {
                    bat '''
                        docker build ^
                        --build-arg VITE_SUPABASE_URL=%SUPABASE_URL% ^
                        --build-arg VITE_SUPABASE_ANON_KEY=%SUPABASE_ANON_KEY% ^
                        -t %DOCKER_IMAGE%:%BUILD_NUMBER% . > build.log 2>&1 || (type build.log & exit /b 1)
                    '''
                }
            }
        }

        stage('Docker Run') {
            when {
                anyOf {
                    changeRequest target: 'dev'
                    branch 'dev'
                    buildingTag()
                }
            }
            steps {
                bat '''
                    docker run -d -p 8081:80 --name classora-ci-%BUILD_NUMBER% %DOCKER_IMAGE%:%BUILD_NUMBER%
                '''
            }
        }

        stage('Smoke Test') {
            when {
                anyOf {
                    changeRequest target: 'dev'
                    branch 'dev'
                    buildingTag()
                }
            }
            steps {
                echo 'Running smoke tests against the container...'
                bat '"%BASH_EXE%" scripts/smoke-test.sh http://localhost:8081 smoke-results.txt'
            }
        }
    }

    post {
        always {
            bat "\"%BASH_EXE%\" scripts/pipeline-report.sh ${currentBuild.currentResult} pipeline-report.txt"
            archiveArtifacts artifacts: 'build.log, smoke-results.txt, pipeline-report.txt', allowEmptyArchive: true
            bat 'docker rm -f classora-ci-%BUILD_NUMBER% 2>NUL || exit /b 0'
        }
    }
}
