pipeline {
    agent {
        kubernetes {
            yamlFile 'lesson-8-9/jenkins-agent.yaml'
        }
    }

    options {
        skipDefaultCheckout()
        disableConcurrentBuilds()
    }

    triggers {
        pollSCM('H/5 * * * *')
    }

    stages {
        stage('Checkout Django') {
            steps {
                container('git') {
                    checkout scm
                    script {
                        def commit = sh(script: 'git rev-parse --short=12 HEAD', returnStdout: true).trim()
                        env.IMAGE_TAG = commit + '-' + env.BUILD_NUMBER
                    }
                }
            }
        }

        stage('Build and push to ECR') {
            steps {
                container(name: 'kaniko', shell: '/busybox/sh') {
                    sh '''#!/busybox/sh
                        set -eu
                        : "${CI_ECR_REPOSITORY:?Missing Jenkins ECR configuration}"
                        export AWS_REGION="$CI_AWS_REGION"
                        export AWS_SDK_LOAD_CONFIG=true
                        export DOCKER_CONFIG=/kaniko/.docker

                        mkdir -p "$DOCKER_CONFIG"
                        printf '{"credHelpers":{"%s":"ecr-login"}}\n' "${CI_ECR_REPOSITORY%%/*}" > "$DOCKER_CONFIG/config.json"

                        /kaniko/executor \
                          --context "dir://$WORKSPACE/lesson-4" \
                          --dockerfile "$WORKSPACE/lesson-4/Dockerfile" \
                          --destination "$CI_ECR_REPOSITORY:$IMAGE_TAG"
                    '''
                }
            }
        }

        stage('Update GitOps main') {
            steps {
                container('git') {
                    withCredentials([gitUsernamePassword(credentialsId: 'gitops-writer', gitToolName: 'Default')]) {
                        sh '''
                            set -eu
                            : "${CI_GITOPS_REPO_URL:?Missing Jenkins GitOps repository URL}"
                            git clone --single-branch --branch main -- "$CI_GITOPS_REPO_URL" gitops
                        '''
                    }
                }

                container('yq') {
                    sh '''
                        set -eu
                        yq -i '.image.tag = strenv(IMAGE_TAG)' gitops/charts/django-app/values.yaml
                    '''
                }

                container('git') {
                    dir('gitops') {
                        withCredentials([gitUsernamePassword(credentialsId: 'gitops-writer', gitToolName: 'Default')]) {
                            sh '''
                                set -eu
                                git add -- charts/django-app/values.yaml
                                if git diff --cached --quiet; then
                                    echo "Image tag is already current"
                                    exit 0
                                fi

                                git -c user.name="Jenkins CI" -c user.email="jenkins@users.noreply.github.com" \
                                  commit -m "Update Django image to $IMAGE_TAG"
                                git push origin HEAD:main
                            '''
                        }
                    }
                }
            }
        }
    }
}
