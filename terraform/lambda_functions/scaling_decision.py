"""
Scaling Decision Lambda Function
Purpose: Analyze CloudWatch metrics and trigger auto-scaling actions
Triggers: CloudWatch Event (Scheduled - Every 5 minutes)
Requirements Reference: Section 2.6 - "Implement Lambda for automated scaling decisions"
"""

import json
import boto3
import os
from datetime import datetime, timedelta

# Initialize AWS clients
cloudwatch = boto3.client('cloudwatch')
ec2 = boto3.client('ec2')
autoscaling = boto3.client('autoscaling')

# Environment variables
ENVIRONMENT = os.environ.get('ENVIRONMENT', 'dev')
CPU_SCALE_UP_THRESHOLD = int(os.environ.get('CPU_SCALE_UP', '80'))
CPU_SCALE_DOWN_THRESHOLD = int(os.environ.get('CPU_SCALE_DOWN', '30'))
MIN_INSTANCES = int(os.environ.get('MIN_INSTANCES', '1'))
MAX_INSTANCES = int(os.environ.get('MAX_INSTANCES', '3'))


def handler(event, context):
    """
    Main Lambda handler - analyzes metrics and makes scaling decisions
    
    Workflow:
    1. Get CloudWatch metrics for container hosts
    2. Calculate average CPU utilization
    3. Decide scaling action (up, down, or none)
    4. Execute scaling if needed
    5. Log results
    
    Args:
        event: CloudWatch scheduled event
        context: Lambda context object
    
    Returns:
        dict: Scaling decision results
    """
    print(f"Scaling Decision Lambda started at {datetime.utcnow().isoformat()}")
    print(f"Environment: {ENVIRONMENT}")
    print(f"Thresholds: Scale Up > {CPU_SCALE_UP_THRESHOLD}%, Scale Down < {CPU_SCALE_DOWN_THRESHOLD}%")
    print(f"Instance limits: {MIN_INSTANCES} - {MAX_INSTANCES}")
    
    scaling_results = {
        'metrics': {},
        'current_state': {},
        'decision': 'none',
        'action_taken': None,
        'errors': []
    }
    
    try:
        # Step 1: Get current container host instances
        container_instances = get_container_host_instances()
        current_count = len(container_instances)
        scaling_results['current_state']['instance_count'] = current_count
        scaling_results['current_state']['instances'] = [i['InstanceId'] for i in container_instances]
        
        print(f"Current container hosts: {current_count}")
        
        if current_count == 0:
            print("No container host instances found")
            scaling_results['decision'] = 'no_instances'
            return create_response(scaling_results)
        
        # Step 2: Get CPU utilization for each instance
        cpu_utilizations = []
        for instance in container_instances:
            instance_id = instance['InstanceId']
            cpu = get_instance_cpu_utilization(instance_id)
            cpu_utilizations.append({
                'instance_id': instance_id,
                'cpu_percent': cpu
            })
            print(f"Instance {instance_id}: CPU {cpu}%")
        
        scaling_results['metrics']['cpu_utilizations'] = cpu_utilizations
        
        # Step 3: Calculate average CPU
        avg_cpu = sum(c['cpu_percent'] for c in cpu_utilizations) / len(cpu_utilizations)
        scaling_results['metrics']['average_cpu'] = round(avg_cpu, 2)
        print(f"Average CPU utilization: {avg_cpu:.2f}%")
        
        # Step 4: Make scaling decision
        if avg_cpu > CPU_SCALE_UP_THRESHOLD and current_count < MAX_INSTANCES:
            scaling_results['decision'] = 'scale_up'
            new_count = min(current_count + 1, MAX_INSTANCES)
            print(f"Decision: SCALE UP to {new_count} instances")
            
            # Execute scaling
            success = scale_container_hosts(new_count)
            scaling_results['action_taken'] = {
                'action': 'scale_up',
                'from_count': current_count,
                'to_count': new_count,
                'success': success
            }
            
        elif avg_cpu < CPU_SCALE_DOWN_THRESHOLD and current_count > MIN_INSTANCES:
            scaling_results['decision'] = 'scale_down'
            new_count = max(current_count - 1, MIN_INSTANCES)
            print(f"Decision: SCALE DOWN to {new_count} instances")
            
            # Execute scaling
            success = scale_container_hosts(new_count)
            scaling_results['action_taken'] = {
                'action': 'scale_down',
                'from_count': current_count,
                'to_count': new_count,
                'success': success
            }
            
        else:
            scaling_results['decision'] = 'maintain'
            print(f"Decision: MAINTAIN current capacity ({current_count} instances)")
        
    except Exception as e:
        error_msg = f"Error in scaling decision: {str(e)}"
        print(error_msg)
        scaling_results['errors'].append(error_msg)
    
    return create_response(scaling_results)


def get_container_host_instances():
    """
    Get all running container host EC2 instances
    
    Returns:
        list: List of EC2 instance details
    """
    try:
        response = ec2.describe_instances(
            Filters=[
                {'Name': 'tag:Service', 'Values': ['container']},
                {'Name': 'tag:Project', 'Values': ['CloudLearningPlatform']},
                {'Name': 'instance-state-name', 'Values': ['running']}
            ]
        )
        
        instances = []
        for reservation in response['Reservations']:
            for instance in reservation['Instances']:
                instances.append(instance)
        
        return instances
        
    except Exception as e:
        print(f"Error getting container host instances: {str(e)}")
        return []


def get_instance_cpu_utilization(instance_id):
    """
    Get average CPU utilization for an EC2 instance over the last 10 minutes
    
    Args:
        instance_id: EC2 instance ID
    
    Returns:
        float: Average CPU utilization percentage
    """
    try:
        response = cloudwatch.get_metric_statistics(
            Namespace='AWS/EC2',
            MetricName='CPUUtilization',
            Dimensions=[
                {'Name': 'InstanceId', 'Value': instance_id}
            ],
            StartTime=datetime.utcnow() - timedelta(minutes=10),
            EndTime=datetime.utcnow(),
            Period=300,  # 5 minute periods
            Statistics=['Average']
        )
        
        datapoints = response.get('Datapoints', [])
        if datapoints:
            # Get the most recent average
            sorted_datapoints = sorted(datapoints, key=lambda x: x['Timestamp'], reverse=True)
            return round(sorted_datapoints[0]['Average'], 2)
        
        return 0.0
        
    except Exception as e:
        print(f"Error getting CPU for {instance_id}: {str(e)}")
        return 0.0


def scale_container_hosts(desired_count):
    """
    Scale the container host Auto Scaling Group to the desired count
    
    Args:
        desired_count: Target number of instances
    
    Returns:
        bool: True if scaling was successful
    """
    try:
        # Find the Auto Scaling Group for container hosts
        response = autoscaling.describe_auto_scaling_groups(
            Filters=[
                {'Name': 'tag:Service', 'Values': ['container']},
                {'Name': 'tag:Project', 'Values': ['CloudLearningPlatform']}
            ]
        )
        
        groups = response.get('AutoScalingGroups', [])
        
        if not groups:
            print("No Auto Scaling Group found for container hosts")
            # If no ASG exists, log but don't fail
            # In production, you might manage instances directly
            return False
        
        asg_name = groups[0]['AutoScalingGroupName']
        print(f"Updating ASG {asg_name} to {desired_count} instances")
        
        autoscaling.set_desired_capacity(
            AutoScalingGroupName=asg_name,
            DesiredCapacity=desired_count
        )
        
        print(f"Successfully scaled to {desired_count} instances")
        return True
        
    except Exception as e:
        print(f"Error scaling container hosts: {str(e)}")
        return False


def create_response(results):
    """
    Create Lambda response
    
    Args:
        results: Scaling decision results
    
    Returns:
        dict: Lambda response
    """
    return {
        'statusCode': 200,
        'body': json.dumps({
            'message': 'Scaling decision completed',
            'results': results,
            'timestamp': datetime.utcnow().isoformat()
        })
    }


# For local testing
if __name__ == "__main__":
    test_event = {"source": "aws.events"}
    result = handler(test_event, None)
    print(json.dumps(result, indent=2))
