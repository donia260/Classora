pipeline {
    agent any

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
    }
}
